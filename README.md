# 📦 Hoppe Estoque Inteligente Pro

Sistema inteligente de gerenciamento de estoque com controle de validade, alertas automáticos e relatórios avançados.

---

## 🚀 Início Rápido

**Quer começar imediatamente?** Veja o [**QUICKSTART.md**](QUICKSTART.md) - Configuração completa em ~10 minutos!

**Quer entender a estrutura do banco?** Veja o [**DATABASE_DIAGRAM.md**](DATABASE_DIAGRAM.md) - Diagramas visuais completos!

**Precisa de ajuda?** Consulte o [**FAQ.md**](FAQ.md) - Perguntas frequentes e respostas!

**📚 Ver toda a documentação disponível:** [**INDEX_DOCUMENTATION.md**](INDEX_DOCUMENTATION.md)

---

## 📋 Índice

- [🚀 Início Rápido](#-início-rápido)
- [🚀 Tecnologias](#-tecnologias)
- [⚙️ Configuração do Projeto](#️-configuração-do-projeto)
- [🗄️ Configuração do Banco de Dados Supabase](#️-configuração-do-banco-de-dados-supabase)
- [🔄 Estrutura do Banco de Dados](#-estrutura-do-banco-de-dados)
- [💻 Desenvolvimento Local](#-desenvolvimento-local)
- [🚀 Deploy](#-deploy)
- [🐛 Troubleshooting](#-troubleshooting)
- [📚 Documentação Adicional](#-documentação-adicional)
- [✅ Checklist de Configuração](#-checklist-de-configuração)

## 🚀 Tecnologias

Este projeto é construído com:

- **Vite** - Build tool e dev server
- **TypeScript** - Tipagem estática
- **React** - Interface do usuário
- **shadcn-ui** - Componentes UI
- **Tailwind CSS** - Estilização
- **Supabase** - Backend e banco de dados PostgreSQL
- **React Router** - Navegação
- **React Hook Form** - Gerenciamento de formulários
- **Zod** - Validação de schemas

## ⚙️ Configuração do Projeto

### Pré-requisitos

- Node.js 18+ e npm instalados - [instalar com nvm](https://github.com/nvm-sh/nvm#installing-and-updating)
- Conta no [Supabase](https://supabase.com)
- Git instalado

### 1️⃣ Clonar o Repositório

```bash
git clone <YOUR_GIT_URL>
cd hoppe-estoque-inteligente-pro-main
```

### 2️⃣ Instalar Dependências

```bash
npm install
```

### 3️⃣ Configurar Variáveis de Ambiente

Crie um arquivo `.env` na raiz do projeto com suas credenciais do Supabase:

```env
VITE_SUPABASE_URL=https://seu-projeto.supabase.co
VITE_SUPABASE_ANON_KEY=sua-chave-anon-key
```

> 💡 Você encontrará essas credenciais no painel do Supabase em: **Settings > API**

---

## 🗄️ Configuração do Banco de Dados Supabase

### ⚠️ IMPORTANTE: Siga esta ordem exatamente

Este guia assume que você está criando o banco de dados **do zero**. Se você já tem alguma estrutura, pode precisar ajustar os scripts.

### Passo 1: Criar Projeto no Supabase

1. Acesse [https://supabase.com](https://supabase.com)
2. Clique em **New Project**
3. Preencha:
   - **Name**: Hoppe Estoque (ou nome de sua preferência)
   - **Database Password**: Crie uma senha forte e **salve-a**
   - **Region**: Escolha a região mais próxima
4. Aguarde a criação do projeto (pode levar alguns minutos)

### Passo 2: Acessar o SQL Editor

1. No painel do Supabase, vá em **SQL Editor** (menu lateral esquerdo)
2. Clique em **New Query**

### Passo 3: Executar a Migração Completa

Cole o conteúdo do arquivo `supabase/migrations/000_complete_setup.sql` no SQL Editor e execute (Ctrl+Enter ou clique em **Run**).

**O que este script faz:**

1. ✅ Cria o tipo enum `plan_type` (free, pro)
2. ✅ Cria todas as tabelas necessárias:
   - `plans` - Planos de assinatura
   - `empresas` - Dados das empresas
   - `profiles` - Perfis dos usuários
   - `subscriptions` - Assinaturas ativas
   - `produtos` - Produtos do estoque
   - `categorias` - Categorias de produtos
3. ✅ Insere plano Free padrão (100 produtos, 1 usuário)
4. ✅ Cria função `handle_new_user()` - Cria empresa/perfil/subscription automaticamente no registro
5. ✅ Cria trigger `on_auth_user_created` - Executa a função quando um usuário se cadastra
6. ✅ Configura políticas RLS (Row Level Security) para todas as tabelas
7. ✅ Cria função `check_plan_limits()` - Verifica limites do plano
8. ✅ Adiciona índices para melhor performance
9. ✅ Configura permissões (GRANT)

**Resultado esperado:**

Você verá mensagens como:
```
✓ Migração completa aplicada com sucesso!
✓ Plano free criado
✓ Função handle_new_user criada
✓ Trigger on_auth_user_created criado
✓ Políticas RLS configuradas
✓ Sistema pronto para registro de usuários
```

### Passo 4: Verificar a Instalação

Execute este script de verificação no SQL Editor:

```sql
-- Verificar se tudo está configurado corretamente
SELECT 
  'Plans' as tabela, 
  COUNT(*) as registros 
FROM plans
UNION ALL
SELECT 'Empresas', COUNT(*) FROM empresas
UNION ALL
SELECT 'Profiles', COUNT(*) FROM profiles
UNION ALL
SELECT 'Produtos', COUNT(*) FROM produtos
UNION ALL
SELECT 'Categorias', COUNT(*) FROM categorias
UNION ALL
SELECT 'Subscriptions', COUNT(*) FROM subscriptions;

-- Verificar funções
SELECT 
  'Funções' as tipo,
  COUNT(*) as total
FROM pg_proc 
WHERE proname IN ('handle_new_user', 'check_plan_limits');

-- Verificar triggers
SELECT 
  'Triggers' as tipo,
  COUNT(*) as total
FROM pg_trigger 
WHERE tgname = 'on_auth_user_created';
```

**Resultado esperado:**

```
Plans          | 1  (deve ter o plano free)
Empresas       | 0  (vazio até criar usuários)
Profiles       | 0  (vazio até criar usuários)
Produtos       | 0  (vazio inicialmente)
Categorias     | 0  (vazio inicialmente)
Subscriptions  | 0  (vazio até criar usuários)
Funções        | 2  (handle_new_user e check_plan_limits)
Triggers       | 1  (on_auth_user_created)
```

### Passo 5: Configurar Autenticação

1. Vá em **Authentication > Settings** (menu lateral)
2. Configure **Email Auth**:
   - ✅ Enable Email Provider
   - ✅ Enable Email Confirmations (opcional, mas recomendado)
3. Configure **Site URL** e **Redirect URLs**:
   - Site URL: `http://localhost:5173` (desenvolvimento)
   - Redirect URLs: `http://localhost:5173/**, https://seu-dominio.com/**`

### Passo 6: Configurar Políticas de Email (Opcional)

Se você habilitou confirmação de email:

1. Vá em **Authentication > Email Templates**
2. Personalize os templates de:
   - Confirm signup
   - Magic Link
   - Reset Password

---

## 🔄 Estrutura do Banco de Dados

### Diagrama de Relacionamentos

```
┌─────────────┐
│    plans    │
│  (Planos)   │
└──────┬──────┘
       │
       │ current_plan_id
       │
┌──────▼──────────┐         ┌──────────────┐
│    empresas     │◄────────┤  profiles    │
│   (Empresas)    │         │  (Usuários)  │
└────────┬────────┘         └──────────────┘
         │                         │
         │ empresa_id             │ empresa_id
         │                         │
    ┌────▼────────┐         ┌─────▼────────┐
    │  produtos   │         │ categorias   │
    │ (Produtos)  │         │(Categorias)  │
    └─────────────┘         └──────────────┘
         │
         │ empresa_id
         │
    ┌────▼──────────┐
    │subscriptions  │
    │(Assinaturas)  │
    └───────────────┘
```

### Tabelas Principais

#### `plans`
Planos de assinatura do sistema
- `id` (uuid) - PK
- `name` (text) - Nome do plano
- `type` (plan_type) - free ou pro
- `max_products` (int) - Limite de produtos
- `max_users` (int) - Limite de usuários
- `price_brl` (numeric) - Preço em reais
- `features` (jsonb) - Recursos do plano

#### `empresas`
Dados das empresas clientes
- `id` (uuid) - PK
- `nome` (text) - Nome da empresa
- `cnpj` (text) - CNPJ
- `segmento` (text) - Segmento de atuação
- `current_plan_id` (uuid) - FK para plans

#### `profiles`
Perfis dos usuários (vinculados ao auth.users do Supabase)
- `id` (uuid) - PK, mesmo ID do auth.users
- `nome` (text) - Nome completo
- `email` (text) - Email (unique)
- `empresa_id` (uuid) - FK para empresas
- `cargo` (text) - Cargo do usuário
- `avatar_url` (text) - URL do avatar

#### `produtos`
Produtos do estoque
- `id` (uuid) - PK
- `nome` (text) - Nome do produto
- `descricao` (text) - Descrição
- `preco` (numeric) - Preço
- `quantidade` (int) - Quantidade em estoque
- `validade` (date) - Data de validade
- `empresa_id` (uuid) - FK para empresas
- `categoria_id` (uuid) - FK para categorias

#### `categorias`
Categorias de produtos
- `id` (uuid) - PK
- `nome` (text) - Nome da categoria
- `cor` (text) - Cor para identificação
- `empresa_id` (uuid) - FK para empresas

#### `subscriptions`
Assinaturas ativas das empresas
- `id` (uuid) - PK
- `empresa_id` (uuid) - FK para empresas
- `plan_id` (uuid) - FK para plans
- `status` (text) - active, cancelled, expired
- `started_at` (timestamp) - Data de início
- `expires_at` (timestamp) - Data de expiração

---

## 💻 Desenvolvimento Local

### Iniciar o servidor de desenvolvimento

```bash
npm run dev
```

O aplicativo estará disponível em: `http://localhost:5173`

### Scripts disponíveis

```bash
npm run dev          # Inicia servidor de desenvolvimento
npm run build        # Build para produção
npm run preview      # Preview do build de produção
npm run lint         # Executa o linter
```

### Estrutura de Pastas

```
src/
├── components/       # Componentes React
│   ├── auth/        # Componentes de autenticação
│   ├── dashboard/   # Componentes do dashboard
│   ├── produtos/    # Componentes de produtos
│   ├── categorias/  # Componentes de categorias
│   ├── alertas/     # Componentes de alertas
│   └── ui/          # Componentes UI (shadcn)
├── contexts/        # Contextos React (AuthContext, etc)
├── hooks/           # Custom hooks
├── pages/           # Páginas da aplicação
├── types/           # Definições de tipos TypeScript
├── utils/           # Funções utilitárias
└── integrations/    # Integrações (Supabase)

supabase/
├── migrations/      # Migrações do banco de dados
├── schema.sql       # Schema completo do banco
└── config.toml      # Configuração do Supabase
```

---

## 🚀 Deploy

### Deploy no Vercel (Recomendado)

1. Faça push do código para o GitHub
2. Acesse [vercel.com](https://vercel.com)
3. Clique em **New Project**
4. Importe seu repositório
5. Configure as variáveis de ambiente:
   - `VITE_SUPABASE_URL`
   - `VITE_SUPABASE_ANON_KEY`
6. Clique em **Deploy**

### Deploy no Netlify

1. Faça push do código para o GitHub
2. Acesse [netlify.com](https://netlify.com)
3. Clique em **Add new site > Import an existing project**
4. Conecte seu repositório
5. Configure:
   - Build command: `npm run build`
   - Publish directory: `dist`
6. Adicione as variáveis de ambiente
7. Clique em **Deploy site**

### Deploy via Lovable

1. Acesse [Lovable](https://lovable.dev/projects/4f09a102-6798-4b12-998e-890f32e03ad7)
2. Clique em **Share > Publish**
3. Siga as instruções

### Configurar Domínio Customizado

**Vercel:**
1. Vá em **Settings > Domains**
2. Adicione seu domínio
3. Configure o DNS conforme instruções

**Netlify:**
1. Vá em **Domain settings**
2. Adicione custom domain
3. Configure o DNS

**Lovable:**
1. Vá em **Project > Settings > Domains**
2. Clique em **Connect Domain**
3. Siga o [guia oficial](https://docs.lovable.dev/tips-tricks/custom-domain#step-by-step-guide)

---

## 🐛 Troubleshooting

### Problema: Erro 401 ao registrar usuário

**Causa:** As políticas RLS não estão configuradas corretamente.

**Solução:**
1. Execute a migração `supabase/migrations/002_fix_rls_policies.sql`
2. Ou execute novamente a migração completa `000_complete_setup.sql`

### Problema: Loop infinito ao cadastrar produto

**Causa:** A função `check_plan_limits` não existe no banco.

**Solução:**
1. Execute `supabase/migrations/003_create_check_plan_limits.sql`
2. Ou execute a migração completa `000_complete_setup.sql`
3. Veja o guia completo em: `FIX_LOOP_PRODUTO.md`

### Problema: Empresa não é criada no registro

**Causa:** A trigger `handle_new_user` não está configurada.

**Solução:**
1. Execute a migração `supabase/migrations/001_fix_user_registration.sql`
2. Ou execute a migração completa `000_complete_setup.sql`
3. Veja o guia completo em: `REGISTRO_EMPRESA_FIX.md`

### Problema: "Invalid login credentials"

**Possíveis causas:**
- Email não confirmado (se você habilitou confirmação)
- Senha incorreta
- Usuário não existe

**Soluções:**
1. Verifique se o email foi confirmado (check inbox/spam)
2. Use "Esqueci minha senha" para resetar
3. Verifique se o usuário existe em **Authentication > Users**

### Problema: Tabelas não aparecem no Supabase

**Causa:** A migração não foi executada ou falhou.

**Solução:**
1. Vá em **Database > Schema Visualizer**
2. Se não houver tabelas, execute a migração `000_complete_setup.sql`
3. Verifique erros no **Database > Logs**

### Problema: Erro de permissão ao acessar tabelas

**Causa:** Políticas RLS muito restritivas ou GRANTs não configurados.

**Solução:**
1. Execute o script de verificação do README
2. Reaplique a migração `002_fix_rls_policies.sql`
3. Verifique em **Authentication > Policies** se as policies estão ativas

### Verificar Logs do Supabase

Para debug detalhado:
1. Vá em **Logs** no menu lateral
2. Selecione **Database Logs**
3. Filtre por sua empresa/usuário
4. Procure por NOTICE e ERROR

---

## 📚 Documentação Adicional

### Arquivos de Ajuda

- 📖 **[README.md](README.md)** - Documentação completa (este arquivo)
- 🚀 **[QUICKSTART.md](QUICKSTART.md)** - Configuração rápida em ~10 minutos
- 🗄️ **[DATABASE_DIAGRAM.md](DATABASE_DIAGRAM.md)** - Diagramas visuais da estrutura do banco
- ❓ **[FAQ.md](FAQ.md)** - Perguntas frequentes e respostas
- 🛠️ **[ADMIN_COMMANDS.md](ADMIN_COMMANDS.md)** - Comandos SQL úteis para administração
- 📝 `COMO_APLICAR_MIGRAÇÃO.md` - Guia rápido para aplicar migrações
- 🔧 `FIX_LOOP_PRODUTO.md` - Correção do loop infinito ao cadastrar produto
- 🏢 `REGISTRO_EMPRESA_FIX.md` - Correção da criação de empresa no registro

### Migrações Disponíveis

1. **`000_complete_setup.sql`** - Configuração completa do zero
   - Use quando criar o banco pela primeira vez
   - Contém tudo: tabelas, funções, triggers, policies, índices

2. **`001_fix_user_registration.sql`** - Corrige registro de usuários
   - Cria trigger `handle_new_user`
   - Garante que empresa/perfil/subscription sejam criados

3. **`002_fix_rls_policies.sql`** - Corrige políticas de segurança
   - Configura RLS para todas as tabelas
   - Permite acesso adequado aos dados

4. **`003_create_check_plan_limits.sql`** - Cria função de verificação de limites
   - Verifica se empresa pode adicionar mais produtos/usuários
   - Previne ultrapassar limites do plano

### Scripts de Teste

- `supabase/test_registration_setup.sql` - Verifica se tudo está configurado

---

## 🤝 Contribuindo

1. Fork o projeto
2. Crie uma branch para sua feature (`git checkout -b feature/NovaFeature`)
3. Commit suas mudanças (`git commit -m 'Adiciona NovaFeature'`)
4. Push para a branch (`git push origin feature/NovaFeature`)
5. Abra um Pull Request

---

## 📄 Licença

Este projeto está sob a licença MIT.

---

## 📞 Suporte

- **Documentação do Supabase**: [https://supabase.com/docs](https://supabase.com/docs)
- **Documentação do Vite**: [https://vitejs.dev](https://vitejs.dev)
- **Documentação do React**: [https://react.dev](https://react.dev)
- **shadcn/ui**: [https://ui.shadcn.com](https://ui.shadcn.com)

---

## ✅ Checklist de Configuração

Use este checklist para garantir que tudo está configurado corretamente:

### Backend (Supabase)
- [ ] Projeto criado no Supabase
- [ ] Credenciais (URL e ANON_KEY) copiadas
- [ ] Migração `000_complete_setup.sql` executada
- [ ] Script de verificação executado com sucesso
- [ ] Plano Free criado na tabela `plans`
- [ ] Funções `handle_new_user` e `check_plan_limits` criadas
- [ ] Trigger `on_auth_user_created` ativo
- [ ] Políticas RLS configuradas
- [ ] Email Auth habilitado

### Frontend
- [ ] Repositório clonado
- [ ] Dependências instaladas (`npm install`)
- [ ] Arquivo `.env` criado com credenciais
- [ ] Servidor de desenvolvimento rodando (`npm run dev`)
- [ ] Aplicação acessível em `http://localhost:5173`

### Testes
- [ ] Cadastro de usuário funcionando
- [ ] Empresa criada automaticamente
- [ ] Login funcionando
- [ ] Dashboard carregando dados da empresa
- [ ] Cadastro de produto funcionando (sem loop)
- [ ] Verificação de limites do plano funcionando

---

**Pronto! Seu sistema está configurado e pronto para uso.** 🎉
