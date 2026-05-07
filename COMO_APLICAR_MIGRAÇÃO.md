# 🚀 Guia Rápido: Resolver Erro 401 no Registro

## ❌ Problema
Erro 401 ao tentar registrar usuário: "Failed to load resource: the server responded with a status of 401"

## ✅ Solução

### Passo 1: Aplicar a Migração no Supabase

1. Acesse: https://app.supabase.com
2. Selecione seu projeto: **pxfoybciyandaxvlhrxb**
3. Vá em **SQL Editor** (no menu lateral)
4. Clique em **New Query**
5. Cole o conteúdo completo do arquivo: `supabase/migrations/000_complete_setup.sql`
6. Clique em **Run** (ou pressione Ctrl+Enter)
7. Aguarde a mensagem de sucesso

### Passo 2: Verificar se Funcionou

Execute este comando no SQL Editor:

```sql
-- Verificar se tudo está configurado
SELECT 'Plans' as tabela, COUNT(*) as registros FROM plans
UNION ALL
SELECT 'Trigger', COUNT(*) FROM pg_trigger WHERE tgname = 'on_auth_user_created'
UNION ALL
SELECT 'Função', COUNT(*) FROM pg_proc WHERE proname = 'handle_new_user';
```

**Resultado esperado:**
```
Plans     | 1
Trigger   | 1
Função    | 1
```

### Passo 3: Testar o Registro

1. Volte para seu aplicativo
2. Recarregue a página (Ctrl+R)
3. Tente cadastrar um novo usuário
4. Deve funcionar sem erros!

## 📋 O que a Migração Faz

1. ✓ Cria todas as tabelas necessárias (se não existirem)
2. ✓ Cria um plano Free padrão
3. ✓ Cria uma função que automaticamente:
   - Cria a empresa
   - Cria o perfil do usuário
   - Vincula o usuário à empresa
   - Ativa o plano Free
4. ✓ Configura as permissões RLS para permitir:
   - Qualquer um pode ver os planos (mesmo sem login)
   - Usuários autenticados podem criar empresa
   - Usuários podem acessar dados da própria empresa

## 🔍 Verificar os Logs (Opcional)

Para ver os logs da função no Supabase:

1. Vá em **Logs** no menu lateral
2. Selecione **Database Logs**
3. Tente registrar um usuário
4. Você verá mensagens como:
   ```
   Iniciando handle_new_user para usuário [uuid]
   Nome da empresa: [nome]
   Plano free encontrado: [uuid]
   Empresa criada com ID: [uuid]
   Perfil criado para usuário [uuid]
   Subscription criada para empresa [uuid]
   ```

## ❓ Problemas Comuns

### Erro: "Plano free não encontrado"
**Solução:** Execute novamente a migração, especialmente a parte que insere o plano free.

### Erro: "duplicate key value"
**Solução:** Já existe um usuário com esse email. Use outro email ou delete o usuário antigo.

### Erro: "permission denied"
**Solução:** Execute a parte 4 da migração (Políticas RLS).

## 📞 Suporte

Se ainda estiver com problemas, verifique:
1. Console do navegador (F12) para ver erros detalhados
2. Logs do Supabase (Database Logs)
3. Se o email está correto e não foi usado antes

---

**Arquivo da migração completa:** `supabase/migrations/000_complete_setup.sql`
