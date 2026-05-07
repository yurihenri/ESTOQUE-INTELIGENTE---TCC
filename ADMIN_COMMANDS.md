# 🛠️ Comandos Úteis - Administração do Banco de Dados

Este arquivo contém comandos SQL úteis para administração e debug do sistema.

---

## 📊 Consultas de Monitoramento

### Ver Estatísticas Gerais

```sql
-- Resumo do sistema
SELECT 
  'Empresas' as tipo, COUNT(*) as total FROM empresas
UNION ALL
SELECT 'Usuários', COUNT(*) FROM profiles
UNION ALL
SELECT 'Produtos', COUNT(*) FROM produtos
UNION ALL
SELECT 'Categorias', COUNT(*) FROM categorias
UNION ALL
SELECT 'Subscriptions Ativas', COUNT(*) FROM subscriptions WHERE status = 'active'
UNION ALL
SELECT 'Planos', COUNT(*) FROM plans;
```

### Empresas com Mais Produtos

```sql
SELECT 
  e.nome as empresa,
  COUNT(p.id) as total_produtos,
  pl.name as plano,
  pl.max_products as limite
FROM empresas e
LEFT JOIN produtos p ON p.empresa_id = e.id
LEFT JOIN plans pl ON pl.id = e.current_plan_id
GROUP BY e.id, e.nome, pl.name, pl.max_products
ORDER BY total_produtos DESC;
```

### Produtos Próximos do Vencimento

```sql
-- Produtos que vencem nos próximos 30 dias
SELECT 
  p.nome as produto,
  p.validade,
  p.quantidade,
  e.nome as empresa,
  (p.validade - CURRENT_DATE) as dias_para_vencer
FROM produtos p
JOIN empresas e ON e.id = p.empresa_id
WHERE p.validade IS NOT NULL
  AND p.validade BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '30 days'
ORDER BY p.validade ASC;
```

### Produtos Vencidos

```sql
SELECT 
  p.nome as produto,
  p.validade,
  p.quantidade,
  p.preco,
  e.nome as empresa,
  (CURRENT_DATE - p.validade) as dias_vencido
FROM produtos p
JOIN empresas e ON e.id = p.empresa_id
WHERE p.validade < CURRENT_DATE
ORDER BY p.validade ASC;
```

### Empresas no Limite do Plano

```sql
-- Empresas que atingiram 90% do limite de produtos
SELECT 
  e.nome as empresa,
  COUNT(p.id) as produtos_atuais,
  pl.max_products as limite,
  ROUND((COUNT(p.id)::numeric / pl.max_products::numeric * 100), 2) as percentual_uso,
  pl.name as plano
FROM empresas e
LEFT JOIN produtos p ON p.empresa_id = e.id
LEFT JOIN plans pl ON pl.id = e.current_plan_id
GROUP BY e.id, e.nome, pl.max_products, pl.name
HAVING COUNT(p.id)::numeric / pl.max_products::numeric >= 0.9
ORDER BY percentual_uso DESC;
```

---

## 🔧 Manutenção e Correção

### Resetar Senha de Usuário (via Supabase Auth)

```sql
-- No Supabase Dashboard:
-- 1. Vá em Authentication > Users
-- 2. Encontre o usuário
-- 3. Clique nos 3 pontos > Send Password Reset
-- Ou use a API do Supabase no backend
```

### Atualizar Plano de uma Empresa

```sql
-- Mudar para plano Pro
UPDATE empresas
SET current_plan_id = (SELECT id FROM plans WHERE type = 'pro')
WHERE id = 'uuid-da-empresa';

-- Criar/atualizar subscription
INSERT INTO subscriptions (empresa_id, plan_id, status, started_at)
VALUES (
  'uuid-da-empresa',
  (SELECT id FROM plans WHERE type = 'pro'),
  'active',
  NOW()
)
ON CONFLICT (empresa_id) 
DO UPDATE SET 
  plan_id = EXCLUDED.plan_id,
  status = 'active',
  started_at = NOW();
```

### Deletar Empresa e Todos os Dados Relacionados

```sql
-- ATENÇÃO: Isso apaga TODOS os dados da empresa!
-- CASCADE vai deletar produtos, categorias, subscriptions
DELETE FROM empresas WHERE id = 'uuid-da-empresa';

-- Também delete o usuário do auth.users manualmente no Supabase Dashboard
```

### Corrigir Perfil sem Empresa

```sql
-- Listar perfis sem empresa
SELECT id, nome, email 
FROM profiles 
WHERE empresa_id IS NULL;

-- Criar empresa para um perfil órfão
DO $$
DECLARE
  v_profile_id uuid := 'uuid-do-profile';
  v_nova_empresa_id uuid;
  v_plano_free_id uuid;
BEGIN
  -- Buscar plano free
  SELECT id INTO v_plano_free_id FROM plans WHERE type = 'free' LIMIT 1;
  
  -- Criar empresa
  INSERT INTO empresas (nome, current_plan_id)
  VALUES ('Empresa do Usuário', v_plano_free_id)
  RETURNING id INTO v_nova_empresa_id;
  
  -- Vincular perfil à empresa
  UPDATE profiles SET empresa_id = v_nova_empresa_id WHERE id = v_profile_id;
  
  -- Criar subscription
  INSERT INTO subscriptions (empresa_id, plan_id, status, started_at)
  VALUES (v_nova_empresa_id, v_plano_free_id, 'active', NOW());
  
  RAISE NOTICE 'Empresa % criada e vinculada ao perfil %', v_nova_empresa_id, v_profile_id;
END $$;
```

### Limpar Produtos Vencidos Há Mais de 1 Ano

```sql
-- Ver quantos serão deletados (sem deletar ainda)
SELECT COUNT(*) FROM produtos 
WHERE validade < CURRENT_DATE - INTERVAL '1 year';

-- Deletar produtos vencidos há mais de 1 ano
DELETE FROM produtos 
WHERE validade < CURRENT_DATE - INTERVAL '1 year';
```

---

## 🔍 Debug e Verificação

### Verificar Funcionamento da Trigger

```sql
-- Ver definição da função
SELECT prosrc FROM pg_proc WHERE proname = 'handle_new_user';

-- Ver se a trigger está ativa
SELECT * FROM pg_trigger WHERE tgname = 'on_auth_user_created';

-- Testar manualmente (simula o que a trigger faz)
SELECT handle_new_user();  -- Não funciona assim, apenas para ver se existe
```

### Verificar Políticas RLS

```sql
-- Ver todas as políticas da tabela produtos
SELECT 
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual,
  with_check
FROM pg_policies 
WHERE tablename = 'produtos';

-- Ver todas as políticas do schema public
SELECT tablename, policyname FROM pg_policies 
WHERE schemaname = 'public'
ORDER BY tablename, policyname;
```

### Verificar Permissões (GRANT)

```sql
-- Ver permissões da tabela produtos
SELECT 
  grantee,
  privilege_type
FROM information_schema.role_table_grants
WHERE table_name = 'produtos';

-- Ver permissões de funções
SELECT 
  routine_name,
  privilege_type,
  grantee
FROM information_schema.routine_privileges
WHERE routine_name IN ('check_plan_limits', 'handle_new_user');
```

### Verificar Índices

```sql
-- Ver índices de uma tabela
SELECT 
  indexname,
  indexdef
FROM pg_indexes
WHERE tablename = 'produtos';

-- Ver tamanho dos índices
SELECT
  schemaname,
  tablename,
  indexname,
  pg_size_pretty(pg_relation_size(indexrelid)) as index_size
FROM pg_stat_user_indexes
WHERE schemaname = 'public'
ORDER BY pg_relation_size(indexrelid) DESC;
```

---

## 📈 Relatórios

### Relatório de Uso por Empresa

```sql
SELECT 
  e.nome as empresa,
  e.created_at as cadastro_em,
  pl.name as plano,
  COUNT(DISTINCT p.id) as total_produtos,
  COUNT(DISTINCT c.id) as total_categorias,
  COUNT(DISTINCT pr.id) as total_usuarios,
  SUM(p.quantidade * p.preco) as valor_total_estoque
FROM empresas e
LEFT JOIN plans pl ON pl.id = e.current_plan_id
LEFT JOIN produtos p ON p.empresa_id = e.id
LEFT JOIN categorias c ON c.empresa_id = e.id
LEFT JOIN profiles pr ON pr.empresa_id = e.id
GROUP BY e.id, e.nome, e.created_at, pl.name
ORDER BY total_produtos DESC;
```

### Relatório de Produtos por Categoria

```sql
SELECT 
  c.nome as categoria,
  COUNT(p.id) as total_produtos,
  SUM(p.quantidade) as quantidade_total,
  AVG(p.preco) as preco_medio,
  SUM(p.quantidade * p.preco) as valor_total
FROM categorias c
LEFT JOIN produtos p ON p.categoria_id = c.id
GROUP BY c.id, c.nome
ORDER BY total_produtos DESC;
```

### Relatório Financeiro por Empresa

```sql
SELECT 
  e.nome as empresa,
  COUNT(p.id) as total_produtos,
  SUM(p.quantidade) as quantidade_total,
  SUM(p.quantidade * p.preco) as valor_total_estoque,
  AVG(p.preco) as preco_medio_produto,
  MIN(p.preco) as produto_mais_barato,
  MAX(p.preco) as produto_mais_caro
FROM empresas e
LEFT JOIN produtos p ON p.empresa_id = e.id
GROUP BY e.id, e.nome
ORDER BY valor_total_estoque DESC;
```

---

## 🧪 Testes

### Testar Função check_plan_limits

```sql
-- Testar para produtos
SELECT check_plan_limits(
  (SELECT id FROM empresas LIMIT 1),
  'products'
);

-- Testar para usuários
SELECT check_plan_limits(
  (SELECT id FROM empresas LIMIT 1),
  'users'
);

-- Resultado esperado:
-- {
--   "allowed": true,
--   "current": 5,
--   "max": 100,
--   "reason": null
-- }
```

### Criar Dados de Teste

```sql
-- Criar empresa de teste
INSERT INTO empresas (nome, current_plan_id)
VALUES (
  'Empresa Teste',
  (SELECT id FROM plans WHERE type = 'free')
)
RETURNING id;

-- Criar categoria de teste
INSERT INTO categorias (nome, cor, empresa_id)
VALUES (
  'Categoria Teste',
  '#FF5733',
  (SELECT id FROM empresas WHERE nome = 'Empresa Teste')
)
RETURNING id;

-- Criar produtos de teste
INSERT INTO produtos (nome, descricao, preco, quantidade, validade, empresa_id, categoria_id)
SELECT 
  'Produto ' || i,
  'Descrição do produto ' || i,
  RANDOM() * 100,
  FLOOR(RANDOM() * 100),
  CURRENT_DATE + (RANDOM() * 365)::int,
  (SELECT id FROM empresas WHERE nome = 'Empresa Teste'),
  (SELECT id FROM categorias WHERE nome = 'Categoria Teste')
FROM generate_series(1, 10) i;
```

### Limpar Dados de Teste

```sql
-- Deletar empresa de teste (CASCADE deleta produtos e categorias)
DELETE FROM empresas WHERE nome = 'Empresa Teste';
```

---

## 🔐 Segurança

### Ver Usuários Ativos

```sql
-- No Supabase, vá em Authentication > Users
-- Ou use a API do Supabase
```

### Revogar Acesso de um Usuário

```sql
-- Delete o perfil (isso não deleta o auth.users, apenas desvincula)
DELETE FROM profiles WHERE email = 'usuario@exemplo.com';

-- Para deletar do auth.users, use o Dashboard:
-- Authentication > Users > Encontre o usuário > Delete
```

### Auditoria de Alterações

```sql
-- Ver últimas alterações em produtos
SELECT 
  nome,
  created_at,
  updated_at,
  (updated_at - created_at) as tempo_desde_criacao
FROM produtos
ORDER BY updated_at DESC
LIMIT 20;
```

---

## 📝 Backup e Restore

### Backup Manual (via Supabase Dashboard)

1. Vá em **Database > Backups**
2. Clique em **Create Backup**
3. Aguarde a conclusão

### Export de Dados

```sql
-- Exportar todas as empresas (copie o resultado)
SELECT * FROM empresas;

-- Exportar produtos de uma empresa
SELECT * FROM produtos WHERE empresa_id = 'uuid-da-empresa';
```

### Import de Dados

```sql
-- Importar empresa
INSERT INTO empresas (id, nome, cnpj, current_plan_id)
VALUES ('uuid', 'Nome', '12345678000100', (SELECT id FROM plans WHERE type = 'free'));

-- Importar produtos
INSERT INTO produtos (nome, preco, quantidade, empresa_id)
VALUES ('Produto', 10.50, 100, 'uuid-da-empresa');
```

---

## 🚨 Comandos de Emergência

### Recriar Todas as Funções

```sql
-- Execute novamente a migração 000_complete_setup.sql
-- Ou apenas as seções de funções:
-- - handle_new_user()
-- - check_plan_limits()
```

### Recriar Todas as Políticas RLS

```sql
-- Execute novamente a migração 002_fix_rls_policies.sql
```

### Verificar Saúde do Banco

```sql
-- Verificar conexões ativas
SELECT count(*) FROM pg_stat_activity;

-- Verificar tamanho do banco
SELECT pg_size_pretty(pg_database_size(current_database()));

-- Verificar tamanho das tabelas
SELECT 
  schemaname,
  tablename,
  pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) as size
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;
```

---

## 📞 Referências Úteis

- **Supabase SQL Editor**: Dashboard > SQL Editor
- **Supabase Logs**: Dashboard > Logs > Database Logs
- **Supabase Auth**: Dashboard > Authentication > Users
- **Supabase Table Editor**: Dashboard > Table Editor

---

**⚠️ ATENÇÃO:** Sempre faça backup antes de executar comandos de DELETE ou UPDATE em produção!
