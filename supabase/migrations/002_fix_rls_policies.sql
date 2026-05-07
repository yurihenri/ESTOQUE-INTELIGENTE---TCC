-- Migration: Fix RLS Policies for User Registration
-- Description: Configura políticas de segurança para permitir registro de usuários

-- ============================================
-- POLÍTICAS PARA A TABELA PLANS
-- ============================================

-- Permitir leitura pública dos planos (qualquer um pode ver os planos disponíveis)
DROP POLICY IF EXISTS "Permitir leitura pública de planos" ON plans;
CREATE POLICY "Permitir leitura pública de planos"
ON plans FOR SELECT
TO public
USING (true);

-- ============================================
-- POLÍTICAS PARA A TABELA EMPRESAS
-- ============================================

-- Permitir criação de empresa por usuários autenticados (para registro)
DROP POLICY IF EXISTS "Permitir inserção de empresa por usuário autenticado" ON empresas;
CREATE POLICY "Permitir inserção de empresa por usuário autenticado"
ON empresas FOR INSERT
TO authenticated
WITH CHECK (true);

-- Permitir leitura da própria empresa
DROP POLICY IF EXISTS "Usuários podem ler dados da própria empresa" ON empresas;
CREATE POLICY "Usuários podem ler dados da própria empresa"
ON empresas FOR SELECT
TO authenticated
USING (
  id IN (
    SELECT empresa_id FROM profiles WHERE id = auth.uid()
  )
);

-- Permitir atualização da própria empresa
DROP POLICY IF EXISTS "Usuários podem atualizar a própria empresa" ON empresas;
CREATE POLICY "Usuários podem atualizar a própria empresa"
ON empresas FOR UPDATE
TO authenticated
USING (
  id IN (
    SELECT empresa_id FROM profiles WHERE id = auth.uid()
  )
);

-- ============================================
-- POLÍTICAS PARA A TABELA PROFILES
-- ============================================

-- Permitir leitura do próprio perfil
DROP POLICY IF EXISTS "Usuários podem ler o próprio perfil" ON profiles;
CREATE POLICY "Usuários podem ler o próprio perfil"
ON profiles FOR SELECT
TO authenticated
USING (id = auth.uid());

-- Permitir atualização do próprio perfil
DROP POLICY IF EXISTS "Usuários podem atualizar o próprio perfil" ON profiles;
CREATE POLICY "Usuários podem atualizar o próprio perfil"
ON profiles FOR UPDATE
TO authenticated
USING (id = auth.uid());

-- Permitir inserção do próprio perfil (necessário para a trigger)
DROP POLICY IF EXISTS "Permitir inserção de perfil" ON profiles;
CREATE POLICY "Permitir inserção de perfil"
ON profiles FOR INSERT
TO authenticated
WITH CHECK (id = auth.uid());

-- ============================================
-- POLÍTICAS PARA A TABELA SUBSCRIPTIONS
-- ============================================

-- Permitir criação de subscription por usuários autenticados
DROP POLICY IF EXISTS "Permitir inserção de subscription" ON subscriptions;
CREATE POLICY "Permitir inserção de subscription"
ON subscriptions FOR INSERT
TO authenticated
WITH CHECK (
  empresa_id IN (
    SELECT empresa_id FROM profiles WHERE id = auth.uid()
  )
);

-- Permitir leitura de subscriptions da própria empresa
DROP POLICY IF EXISTS "Usuários podem ler subscriptions da empresa" ON subscriptions;
CREATE POLICY "Usuários podem ler subscriptions da empresa"
ON subscriptions FOR SELECT
TO authenticated
USING (
  empresa_id IN (
    SELECT empresa_id FROM profiles WHERE id = auth.uid()
  )
);

-- ============================================
-- POLÍTICAS PARA A TABELA PRODUTOS
-- ============================================

-- Permitir todas as operações nos produtos da própria empresa
DROP POLICY IF EXISTS "Usuários podem gerenciar produtos da empresa" ON produtos;
CREATE POLICY "Usuários podem gerenciar produtos da empresa"
ON produtos FOR ALL
TO authenticated
USING (
  empresa_id IN (
    SELECT empresa_id FROM profiles WHERE id = auth.uid()
  )
)
WITH CHECK (
  empresa_id IN (
    SELECT empresa_id FROM profiles WHERE id = auth.uid()
  )
);

-- ============================================
-- POLÍTICAS PARA A TABELA CATEGORIAS
-- ============================================

-- Permitir todas as operações nas categorias da própria empresa
DROP POLICY IF EXISTS "Usuários podem gerenciar categorias da empresa" ON categorias;
CREATE POLICY "Usuários podem gerenciar categorias da empresa"
ON categorias FOR ALL
TO authenticated
USING (
  empresa_id IN (
    SELECT empresa_id FROM profiles WHERE id = auth.uid()
  )
)
WITH CHECK (
  empresa_id IN (
    SELECT empresa_id FROM profiles WHERE id = auth.uid()
  )
);

-- ============================================
-- HABILITAR RLS EM TODAS AS TABELAS
-- ============================================

ALTER TABLE plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE empresas ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE produtos ENABLE ROW LEVEL SECURITY;
ALTER TABLE categorias ENABLE ROW LEVEL SECURITY;

-- ============================================
-- GRANT PERMISSIONS
-- ============================================

-- Garantir que usuários autenticados podem acessar as tabelas
GRANT SELECT ON plans TO authenticated;
GRANT INSERT, SELECT, UPDATE ON empresas TO authenticated;
GRANT INSERT, SELECT, UPDATE ON profiles TO authenticated;
GRANT INSERT, SELECT ON subscriptions TO authenticated;
GRANT ALL ON produtos TO authenticated;
GRANT ALL ON categorias TO authenticated;

-- Garantir que anônimos podem ler planos (para página de registro)
GRANT SELECT ON plans TO anon;
