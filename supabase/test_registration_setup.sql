-- Script de Verificação: Teste de Registro de Usuário
-- Execute este script no SQL Editor do Supabase para verificar se tudo está configurado corretamente

-- 1. Verificar se a tabela plans existe e tem o plano free
SELECT 
    'Verificando planos...' as step,
    CASE 
        WHEN COUNT(*) > 0 THEN '✓ Plano Free encontrado'
        ELSE '✗ ERRO: Plano Free não encontrado. Execute a migração!'
    END as status,
    COUNT(*) as total_free_plans
FROM plans 
WHERE type = 'free';

-- 2. Verificar se a função handle_new_user existe
SELECT 
    'Verificando função handle_new_user...' as step,
    CASE 
        WHEN COUNT(*) > 0 THEN '✓ Função encontrada'
        ELSE '✗ ERRO: Função não encontrada. Execute a migração!'
    END as status
FROM pg_proc 
WHERE proname = 'handle_new_user';

-- 3. Verificar se o trigger existe
SELECT 
    'Verificando trigger on_auth_user_created...' as step,
    CASE 
        WHEN COUNT(*) > 0 THEN '✓ Trigger encontrado'
        ELSE '✗ ERRO: Trigger não encontrado. Execute a migração!'
    END as status
FROM pg_trigger 
WHERE tgname = 'on_auth_user_created';

-- 4. Verificar estrutura da tabela empresas
SELECT 
    'Verificando tabela empresas...' as step,
    '✓ Tabela existe com ' || COUNT(*) || ' colunas' as status
FROM information_schema.columns 
WHERE table_name = 'empresas';

-- 5. Verificar estrutura da tabela profiles
SELECT 
    'Verificando tabela profiles...' as step,
    '✓ Tabela existe com ' || COUNT(*) || ' colunas' as status
FROM information_schema.columns 
WHERE table_name = 'profiles';

-- 6. Verificar foreign keys
SELECT 
    'Verificando foreign keys...' as step,
    constraint_name,
    table_name,
    '✓ FK configurada' as status
FROM information_schema.table_constraints
WHERE constraint_type = 'FOREIGN KEY'
AND table_name IN ('empresas', 'profiles', 'subscriptions', 'produtos', 'categorias')
ORDER BY table_name;

-- 7. Verificar índices
SELECT 
    'Verificando índices...' as step,
    indexname,
    tablename,
    '✓ Índice criado' as status
FROM pg_indexes
WHERE schemaname = 'public'
AND tablename IN ('profiles', 'empresas', 'subscriptions', 'produtos', 'categorias')
ORDER BY tablename;

-- 8. Verificar dados existentes (apenas contagem)
SELECT 
    'Dados existentes' as category,
    (SELECT COUNT(*) FROM empresas) as total_empresas,
    (SELECT COUNT(*) FROM profiles) as total_profiles,
    (SELECT COUNT(*) FROM subscriptions) as total_subscriptions,
    (SELECT COUNT(*) FROM plans) as total_plans;

-- 9. Verificar se há empresas sem plano
SELECT 
    'Verificando integridade...' as step,
    CASE 
        WHEN COUNT(*) = 0 THEN '✓ Todas as empresas têm plano'
        ELSE '⚠ ' || COUNT(*) || ' empresa(s) sem plano'
    END as status
FROM empresas 
WHERE current_plan_id IS NULL;

-- 10. Verificar se há profiles sem empresa
SELECT 
    'Verificando integridade...' as step,
    CASE 
        WHEN COUNT(*) = 0 THEN '✓ Todos os profiles têm empresa'
        ELSE '⚠ ' || COUNT(*) || ' profile(s) sem empresa'
    END as status
FROM profiles 
WHERE empresa_id IS NULL;

-- RESULTADO ESPERADO:
-- Todos os checks devem retornar ✓ (checkmark)
-- Se algum retornar ✗ ou ⚠, há um problema que precisa ser corrigido
