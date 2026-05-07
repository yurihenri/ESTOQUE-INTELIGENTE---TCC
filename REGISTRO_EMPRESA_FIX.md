# Correção: Criação de Empresa no Registro de Usuários

## Problema Identificado

O sistema não estava criando automaticamente uma empresa no banco de dados quando um novo usuário se cadastrava. Isso causava problemas na autenticação e uso do sistema.

## Correções Implementadas

### 1. Schema do Banco de Dados (`supabase/schema.sql`)

- **Corrigida a ordem de criação das tabelas**: A tabela `plans` agora é criada antes de `empresas` para evitar referências circulares
- **Adicionado `IF NOT EXISTS`** em todas as tabelas para evitar erros ao recriar
- **Adicionado `ON DELETE CASCADE/SET NULL`** nas foreign keys para manter integridade
- **Criada função `handle_new_user()`**: Trigger que cria automaticamente o perfil do usuário quando ele se registra no Supabase Auth
- **Inserção automática do plano Free**: Garante que existe um plano gratuito padrão no sistema

### 2. AuthContext (`src/contexts/AuthContext.tsx`)

O fluxo de registro foi melhorado:

1. **Busca/Cria o plano Free**: Verifica se existe um plano gratuito, senão cria um
2. **Cria a empresa**: Insere a empresa no banco com o plano free associado
3. **Cria a subscription**: Vincula a empresa ao plano free com status ativo
4. **Registra o usuário**: O Supabase Auth cria o usuário e a trigger `handle_new_user()` cria o perfil automaticamente

### 3. Migração SQL (`supabase/migrations/001_fix_user_registration.sql`)

Arquivo de migração que pode ser aplicado diretamente no Supabase:

- Cria a função `handle_new_user()`
- Configura o trigger `on_auth_user_created`
- Garante a existência do plano Free
- Adiciona índices para melhorar performance
- Garante constraint de email único

## Como Aplicar as Correções

### Opção 1: Via Supabase Dashboard (Recomendado)

1. Acesse o [Supabase Dashboard](https://app.supabase.com)
2. Selecione seu projeto
3. Vá em **SQL Editor**
4. Cole o conteúdo do arquivo `supabase/migrations/001_fix_user_registration.sql`
5. Clique em **Run** para executar

### Opção 2: Via Supabase CLI

```bash
# Certifique-se de estar na raiz do projeto
cd c:\Users\arthur.cardoso\Desktop\hoppe-estoque-inteligente-pro-main

# Execute a migração
supabase db push

# Ou aplique manualmente
supabase db execute --file supabase/migrations/001_fix_user_registration.sql
```

### Opção 3: Resetar o Banco (Desenvolvimento Local)

```bash
# ATENÇÃO: Isso apagará todos os dados!
supabase db reset
```

## Verificando se Funcionou

Após aplicar as correções:

1. **Teste o registro de um novo usuário**:
   - Acesse a página de registro
   - Preencha os dados (nome, empresa, email, senha)
   - Clique em "Criar Conta"

2. **Verifique no Supabase Dashboard**:
   - Vá em **Table Editor**
   - Verifique a tabela `empresas`: Deve haver uma nova empresa
   - Verifique a tabela `profiles`: Deve haver um novo perfil com `empresa_id` preenchido
   - Verifique a tabela `subscriptions`: Deve haver uma subscription ativa

3. **Verifique os logs do console**:
   - Abra o DevTools do navegador (F12)
   - Vá na aba **Console**
   - Deve aparecer:
     ```
     Iniciando processo de registro...
     Plano free selecionado: {...}
     Empresa criada com sucesso: {...}
     Subscription criada com sucesso
     Registro completado com sucesso!
     ```

## Estrutura do Fluxo de Registro

```
1. Usuário preenche formulário
   ↓
2. AuthContext.register() é chamado
   ↓
3. Busca/Cria plano Free
   ↓
4. Cria empresa no banco
   ↓
5. Cria subscription ativa
   ↓
6. Chama Supabase Auth signUp
   ↓
7. Trigger handle_new_user() cria perfil automaticamente
   ↓
8. Usuário recebe email de confirmação
   ↓
9. Usuário confirma email e pode fazer login
```

## Pontos de Atenção

- **Email de confirmação**: O Supabase pode estar configurado para exigir confirmação de email. Verifique em **Authentication > Settings > Email Auth**
- **RLS Policies**: Certifique-se de que as políticas de RLS (Row Level Security) estão configuradas para permitir inserção em `empresas`, `profiles` e `subscriptions`
- **Logs**: Sempre verifique os logs do console do navegador e do Supabase para diagnosticar problemas

## Troubleshooting

### Erro: "Erro ao criar empresa"
- Verifique se a tabela `empresas` existe
- Verifique se há policies RLS bloqueando a inserção
- Verifique os logs do Supabase

### Erro: "Perfil não encontrado"
- Verifique se a trigger `on_auth_user_created` está ativa
- Execute a migração novamente
- Verifique se o usuário foi criado em `auth.users`

### Empresa criada mas sem plano
- Verifique se o plano Free existe na tabela `plans`
- Execute: `INSERT INTO plans (name, type, max_products, max_users, price_brl, features) VALUES ('Plano Free', 'free', 100, 1, 0, '{"relatorios_basicos": true}'::jsonb);`

## Suporte

Se ainda estiver com problemas:

1. Verifique os logs do console do navegador
2. Verifique os logs do Supabase Dashboard
3. Execute as queries manualmente no SQL Editor do Supabase para testar
