# 📊 Diagrama do Banco de Dados

## Estrutura Completa

```
┌─────────────────────────────────────────────────────────────────┐
│                     SISTEMA DE ESTOQUE                          │
└─────────────────────────────────────────────────────────────────┘

┌──────────────────┐
│      plans       │  ◄─── Planos de Assinatura (Free, Pro)
├──────────────────┤
│ id (PK)          │
│ name             │
│ type             │  (free | pro)
│ max_products     │  Limite de produtos
│ max_users        │  Limite de usuários
│ price_brl        │  Preço em R$
│ features (json)  │  Recursos do plano
│ created_at       │
└────────┬─────────┘
         │
         │ current_plan_id (FK)
         │
         ▼
┌──────────────────┐
│    empresas      │  ◄─── Empresas Clientes
├──────────────────┤
│ id (PK)          │
│ nome             │
│ cnpj             │
│ segmento         │
│ current_plan_id  │  FK → plans
│ created_at       │
└────────┬─────────┘
         │
         ├─────────────────────────────────────┐
         │                                     │
         │ empresa_id (FK)                     │ empresa_id (FK)
         │                                     │
         ▼                                     ▼
┌──────────────────┐                  ┌──────────────────┐
│    profiles      │                  │  subscriptions   │
├──────────────────┤                  ├──────────────────┤
│ id (PK)          │  auth.users      │ id (PK)          │
│ nome             │  ◄───────        │ empresa_id       │  FK → empresas
│ email (unique)   │                  │ plan_id          │  FK → plans
│ cargo            │                  │ status           │  (active|cancelled|expired)
│ avatar_url       │                  │ stripe_sub_id    │
│ empresa_id       │  FK → empresas   │ started_at       │
│ created_at       │                  │ expires_at       │
└──────────────────┘                  └──────────────────┘

         │ empresa_id (FK)
         │
         ├─────────────────────────────────────┐
         │                                     │
         ▼                                     ▼
┌──────────────────┐                  ┌──────────────────┐
│   categorias     │                  │    produtos      │
├──────────────────┤                  ├──────────────────┤
│ id (PK)          │                  │ id (PK)          │
│ nome             │                  │ nome             │
│ cor              │                  │ descricao        │
│ descricao        │                  │ preco            │
│ empresa_id       │  FK → empresas   │ quantidade       │
│ parent_id        │  FK → categorias │ validade         │  ⚠️ Alertas
│ created_at       │  (auto-ref)      │ codigo_rastreio  │
└──────────────────┘                  │ data_entrada     │
         │                            │ empresa_id       │  FK → empresas
         │                            │ categoria_id     │  FK → categorias
         │ categoria_id (FK)          │ created_at       │
         └────────────────────────────┤ updated_at       │
                                      └──────────────────┘
```

## Fluxo de Registro de Novo Usuário

```
┌──────────────────────────────────────────────────────────────────┐
│                  REGISTRO DE NOVO USUÁRIO                        │
└──────────────────────────────────────────────────────────────────┘

1. Usuário preenche formulário
   └─> nome, empresa, email, senha

2. Frontend chama Supabase Auth
   └─> supabase.auth.signUp({...})

3. Supabase Auth cria usuário
   └─> Insere em auth.users

4. TRIGGER: on_auth_user_created
   └─> Executa função handle_new_user()

5. handle_new_user() faz:
   ├─> Busca plano Free
   ├─> Cria empresa (com plano)
   ├─> Cria perfil (vinculado à empresa)
   └─> Cria subscription (status: active)

6. Resultado:
   ├─> auth.users ─────────> 1 registro ✓
   ├─> empresas ───────────> 1 registro ✓
   ├─> profiles ───────────> 1 registro ✓
   └─> subscriptions ─────> 1 registro ✓
```

## Verificação de Limites do Plano

```
┌──────────────────────────────────────────────────────────────────┐
│              VERIFICAÇÃO DE LIMITES (check_plan_limits)          │
└──────────────────────────────────────────────────────────────────┘

Quando usuário tenta adicionar produto:

1. Frontend chama check_plan_limits(empresa_id, 'products')

2. Função verifica:
   ├─> Busca plano atual da empresa
   ├─> Conta produtos existentes
   └─> Compara: produtos_atual < max_products

3. Retorna JSON:
   {
     "allowed": true/false,
     "current": 5,
     "max": 100,
     "reason": "Limite atingido..." (se falso)
   }

4. Frontend decide:
   ├─> allowed = true  ──> Permite adicionar
   └─> allowed = false ──> Mostra mensagem de upgrade
```

## Row Level Security (RLS)

```
┌──────────────────────────────────────────────────────────────────┐
│                   POLÍTICAS DE SEGURANÇA (RLS)                   │
└──────────────────────────────────────────────────────────────────┘

plans
├─> SELECT: Público (qualquer um pode ver os planos)
└─> INSERT/UPDATE/DELETE: Apenas admin

empresas
├─> SELECT: Usuário só vê a própria empresa
├─> INSERT: Usuários autenticados (para registro)
└─> UPDATE: Usuário só atualiza a própria empresa

profiles
├─> SELECT: Usuário só vê o próprio perfil
├─> INSERT: Permitido (para registro)
└─> UPDATE: Usuário só atualiza o próprio perfil

produtos
├─> ALL: Usuário gerencia produtos da própria empresa
└─> Filtro: WHERE empresa_id = (SELECT empresa_id FROM profiles WHERE id = auth.uid())

categorias
├─> ALL: Usuário gerencia categorias da própria empresa
└─> Filtro: WHERE empresa_id = (SELECT empresa_id FROM profiles WHERE id = auth.uid())

subscriptions
├─> SELECT: Usuário vê subscriptions da própria empresa
└─> INSERT: Usuário cria subscriptions da própria empresa
```

## Índices para Performance

```
┌──────────────────────────────────────────────────────────────────┐
│                          ÍNDICES                                 │
└──────────────────────────────────────────────────────────────────┘

profiles
├─> idx_profiles_empresa_id   (empresa_id)
└─> idx_profiles_email        (email)

empresas
└─> idx_empresas_current_plan_id (current_plan_id)

subscriptions
├─> idx_subscriptions_empresa_id (empresa_id)
└─> idx_subscriptions_plan_id    (plan_id)

produtos
└─> idx_produtos_empresa_id (empresa_id)

categorias
└─> idx_categorias_empresa_id (empresa_id)
```

## Relacionamentos de Cascade

```
┌──────────────────────────────────────────────────────────────────┐
│                   COMPORTAMENTO DE DELETE                        │
└──────────────────────────────────────────────────────────────────┘

DELETE empresa
├─> CASCADE  produtos       (todos os produtos são deletados)
├─> CASCADE  categorias     (todas as categorias são deletadas)
├─> CASCADE  subscriptions  (todas as subscriptions são deletadas)
└─> SET NULL profiles       (profiles ficam sem empresa)

DELETE categoria
├─> CASCADE  sub-categorias (categorias filhas são deletadas)
└─> SET NULL produtos       (produtos ficam sem categoria)

DELETE profile
└─> Nenhum efeito em outras tabelas
```

## Planos de Assinatura

```
┌──────────────────────────────────────────────────────────────────┐
│                      PLANOS DISPONÍVEIS                          │
└──────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│ PLANO FREE (Padrão)                                             │
├─────────────────────────────────────────────────────────────────┤
│ • Max Produtos: 100                                             │
│ • Max Usuários: 1                                               │
│ • Preço: R$ 0,00                                                │
│ • Recursos:                                                     │
│   ✓ Relatórios básicos                                          │
│   ✓ Alertas de vencimento                                       │
│   ✗ Suporte por email                                           │
│   ✗ Integração API                                              │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│ PLANO PRO                                                       │
├─────────────────────────────────────────────────────────────────┤
│ • Max Produtos: Ilimitado                                       │
│ • Max Usuários: Ilimitado                                       │
│ • Preço: R$ 99,90/mês                                           │
│ • Recursos:                                                     │
│   ✓ Relatórios avançados                                        │
│   ✓ Alertas de vencimento                                       │
│   ✓ Suporte por email                                           │
│   ✓ Integração API                                              │
│   ✓ Dashboard avançado                                          │
│   ✓ Exportação de dados                                         │
└─────────────────────────────────────────────────────────────────┘
```

## Funções Personalizadas

```
┌──────────────────────────────────────────────────────────────────┐
│                    FUNÇÕES DO BANCO DE DADOS                     │
└──────────────────────────────────────────────────────────────────┘

1. handle_new_user()
   ├─> Tipo: TRIGGER FUNCTION
   ├─> Executa: AFTER INSERT ON auth.users
   ├─> Propósito: Criar empresa, perfil e subscription automaticamente
   └─> Retorno: NEW

2. check_plan_limits(empresa_uuid, limit_type)
   ├─> Tipo: FUNCTION
   ├─> Parâmetros:
   │   ├─> empresa_uuid (uuid)  - ID da empresa
   │   └─> limit_type (text)    - 'products' ou 'users'
   ├─> Propósito: Verificar se empresa pode adicionar mais recursos
   └─> Retorno: JSONB
       {
         "allowed": boolean,
         "current": integer,
         "max": integer,
         "reason": text
       }
```

## Ordem de Criação

```
Para criar o banco do ZERO, siga esta ordem exata:

1️⃣  CREATE TYPE plan_type (enum)
2️⃣  CREATE TABLE plans (primeiro, pois empresas depende dele)
3️⃣  CREATE TABLE empresas
4️⃣  CREATE TABLE profiles
5️⃣  CREATE TABLE subscriptions
6️⃣  CREATE TABLE categorias
7️⃣  CREATE TABLE produtos
8️⃣  INSERT plano Free padrão
9️⃣  CREATE FUNCTION handle_new_user()
🔟 CREATE TRIGGER on_auth_user_created
1️⃣1️⃣ CREATE FUNCTION check_plan_limits()
1️⃣2️⃣ CREATE POLICIES (RLS)
1️⃣3️⃣ GRANT PERMISSIONS
1️⃣4️⃣ CREATE INDEXES

✅ Use o arquivo: supabase/migrations/000_complete_setup.sql
   (Ele já faz tudo isso na ordem correta!)
```
