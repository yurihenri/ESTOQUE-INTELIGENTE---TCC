-- ============================================
-- MIGRATION: Complete User Registration Fix
-- Description: Configura todo o fluxo de registro de usuários
-- ============================================

-- ============================================
-- PARTE 1: ESTRUTURA DAS TABELAS
-- ============================================

-- Enum para tipos de plano
DO $$ BEGIN
    CREATE TYPE plan_type AS ENUM ('free', 'pro');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- Tabela: plans (criar primeiro, pois empresas depende dela)
CREATE TABLE IF NOT EXISTS plans (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    name text NOT NULL,
    type plan_type NOT NULL,
    max_products integer NOT NULL,
    max_users integer NOT NULL,
    price_brl numeric NOT NULL,
    features jsonb NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now()
);

-- Tabela: empresas
CREATE TABLE IF NOT EXISTS empresas (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    nome text NOT NULL,
    cnpj text,
    segmento text,
    created_at timestamptz NOT NULL DEFAULT now(),
    current_plan_id uuid,
    CONSTRAINT empresas_current_plan_id_fkey FOREIGN KEY (current_plan_id) REFERENCES plans(id)
);

-- Tabela: profiles
CREATE TABLE IF NOT EXISTS profiles (
    id uuid PRIMARY KEY,
    nome text NOT NULL,
    email text NOT NULL UNIQUE,
    cargo text,
    avatar_url text,
    empresa_id uuid,
    created_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT profiles_empresa_id_fkey FOREIGN KEY (empresa_id) REFERENCES empresas(id) ON DELETE SET NULL
);

-- Tabela: subscriptions
CREATE TABLE IF NOT EXISTS subscriptions (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    empresa_id uuid NOT NULL,
    plan_id uuid NOT NULL,
    status text NOT NULL,
    stripe_subscription_id text,
    started_at timestamptz NOT NULL DEFAULT now(),
    expires_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT subscriptions_empresa_id_fkey FOREIGN KEY (empresa_id) REFERENCES empresas(id) ON DELETE CASCADE,
    CONSTRAINT subscriptions_plan_id_fkey FOREIGN KEY (plan_id) REFERENCES plans(id)
);

-- Tabela: categorias
CREATE TABLE IF NOT EXISTS categorias (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    nome text NOT NULL,
    cor text,
    descricao text,
    empresa_id uuid NOT NULL,
    parent_id uuid,
    created_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT categorias_empresa_id_fkey FOREIGN KEY (empresa_id) REFERENCES empresas(id) ON DELETE CASCADE,
    CONSTRAINT categorias_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES categorias(id) ON DELETE CASCADE
);

-- Tabela: produtos
CREATE TABLE IF NOT EXISTS produtos (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    nome text NOT NULL,
    descricao text,
    preco numeric NOT NULL,
    quantidade integer NOT NULL DEFAULT 0,
    validade date,
    codigo_rastreio text,
    data_entrada date NOT NULL DEFAULT now(),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    empresa_id uuid NOT NULL,
    categoria_id uuid,
    CONSTRAINT produtos_empresa_id_fkey FOREIGN KEY (empresa_id) REFERENCES empresas(id) ON DELETE CASCADE,
    CONSTRAINT produtos_categoria_id_fkey FOREIGN KEY (categoria_id) REFERENCES categorias(id) ON DELETE SET NULL
);

-- ============================================
-- PARTE 2: INSERIR PLANO FREE PADRÃO
-- ============================================

INSERT INTO plans (name, type, max_products, max_users, price_brl, features)
SELECT 
    'Plano Free',
    'free'::plan_type,
    100,
    1,
    0,
    '{"relatorios_basicos": true, "alertas_vencimento": true, "suporte_email": false, "integracao_api": false}'::jsonb
WHERE NOT EXISTS (
    SELECT 1 FROM plans WHERE type = 'free'::plan_type
);

-- ============================================
-- PARTE 3: FUNÇÃO E TRIGGER PARA CRIAR EMPRESA/PERFIL/SUBSCRIPTION
-- ============================================

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
  nova_empresa_id uuid;
  plano_free_id uuid;
  nome_empresa text;
BEGIN
  -- Log para debug
  RAISE NOTICE 'Iniciando handle_new_user para usuário %', NEW.id;
  
  -- Pega o nome da empresa dos metadados
  nome_empresa := NEW.raw_user_meta_data->>'empresa';
  
  IF nome_empresa IS NULL OR nome_empresa = '' THEN
    nome_empresa := 'Empresa ' || SPLIT_PART(NEW.email, '@', 1);
  END IF;
  
  RAISE NOTICE 'Nome da empresa: %', nome_empresa;
  
  -- 1. Busca o plano free
  SELECT id INTO plano_free_id
  FROM public.plans
  WHERE type = 'free'
  LIMIT 1;
  
  IF plano_free_id IS NULL THEN
    RAISE EXCEPTION 'Plano free não encontrado. Execute as migrações primeiro.';
  END IF;
  
  RAISE NOTICE 'Plano free encontrado: %', plano_free_id;
  
  -- 2. Cria a empresa
  INSERT INTO public.empresas (nome, current_plan_id, created_at)
  VALUES (nome_empresa, plano_free_id, NOW())
  RETURNING id INTO nova_empresa_id;
  
  RAISE NOTICE 'Empresa criada com ID: %', nova_empresa_id;
  
  -- 3. Cria o perfil do usuário
  INSERT INTO public.profiles (id, nome, email, empresa_id, created_at)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'nome', SPLIT_PART(NEW.email, '@', 1)),
    NEW.email,
    nova_empresa_id,
    NOW()
  )
  ON CONFLICT (id) DO UPDATE SET
    nome = COALESCE(EXCLUDED.nome, profiles.nome),
    email = COALESCE(EXCLUDED.email, profiles.email),
    empresa_id = COALESCE(EXCLUDED.empresa_id, profiles.empresa_id);
  
  RAISE NOTICE 'Perfil criado para usuário %', NEW.id;
  
  -- 4. Cria a subscription ativa
  INSERT INTO public.subscriptions (empresa_id, plan_id, status, started_at, created_at)
  VALUES (nova_empresa_id, plano_free_id, 'active', NOW(), NOW());
  
  RAISE NOTICE 'Subscription criada para empresa %', nova_empresa_id;
  
  RETURN NEW;
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE 'Erro em handle_new_user: %', SQLERRM;
    RAISE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Remover trigger existente se houver
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

-- Criar trigger para criar empresa, perfil e subscription automaticamente
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================
-- PARTE 4: POLÍTICAS RLS (Row Level Security)
-- ============================================

-- Habilitar RLS em todas as tabelas
ALTER TABLE plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE empresas ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE produtos ENABLE ROW LEVEL SECURITY;
ALTER TABLE categorias ENABLE ROW LEVEL SECURITY;

-- POLÍTICAS PARA PLANS
DROP POLICY IF EXISTS "Permitir leitura pública de planos" ON plans;
CREATE POLICY "Permitir leitura pública de planos"
ON plans FOR SELECT
TO public
USING (true);

-- POLÍTICAS PARA EMPRESAS
DROP POLICY IF EXISTS "Permitir inserção de empresa por usuário autenticado" ON empresas;
CREATE POLICY "Permitir inserção de empresa por usuário autenticado"
ON empresas FOR INSERT
TO authenticated
WITH CHECK (true);

DROP POLICY IF EXISTS "Usuários podem ler dados da própria empresa" ON empresas;
CREATE POLICY "Usuários podem ler dados da própria empresa"
ON empresas FOR SELECT
TO authenticated
USING (
  id IN (
    SELECT empresa_id FROM profiles WHERE id = auth.uid()
  )
);

DROP POLICY IF EXISTS "Usuários podem atualizar a própria empresa" ON empresas;
CREATE POLICY "Usuários podem atualizar a própria empresa"
ON empresas FOR UPDATE
TO authenticated
USING (
  id IN (
    SELECT empresa_id FROM profiles WHERE id = auth.uid()
  )
);

-- POLÍTICAS PARA PROFILES
DROP POLICY IF EXISTS "Usuários podem ler o próprio perfil" ON profiles;
CREATE POLICY "Usuários podem ler o próprio perfil"
ON profiles FOR SELECT
TO authenticated
USING (id = auth.uid());

DROP POLICY IF EXISTS "Usuários podem atualizar o próprio perfil" ON profiles;
CREATE POLICY "Usuários podem atualizar o próprio perfil"
ON profiles FOR UPDATE
TO authenticated
USING (id = auth.uid());

DROP POLICY IF EXISTS "Permitir inserção de perfil" ON profiles;
CREATE POLICY "Permitir inserção de perfil"
ON profiles FOR INSERT
TO authenticated
WITH CHECK (id = auth.uid());

-- POLÍTICAS PARA SUBSCRIPTIONS
DROP POLICY IF EXISTS "Permitir inserção de subscription" ON subscriptions;
CREATE POLICY "Permitir inserção de subscription"
ON subscriptions FOR INSERT
TO authenticated
WITH CHECK (
  empresa_id IN (
    SELECT empresa_id FROM profiles WHERE id = auth.uid()
  )
);

DROP POLICY IF EXISTS "Usuários podem ler subscriptions da empresa" ON subscriptions;
CREATE POLICY "Usuários podem ler subscriptions da empresa"
ON subscriptions FOR SELECT
TO authenticated
USING (
  empresa_id IN (
    SELECT empresa_id FROM profiles WHERE id = auth.uid()
  )
);

-- POLÍTICAS PARA PRODUTOS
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

-- POLÍTICAS PARA CATEGORIAS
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
-- PARTE 5: GRANT PERMISSIONS
-- ============================================

GRANT SELECT ON plans TO authenticated, anon;
GRANT INSERT, SELECT, UPDATE ON empresas TO authenticated;
GRANT INSERT, SELECT, UPDATE ON profiles TO authenticated;
GRANT INSERT, SELECT ON subscriptions TO authenticated;
GRANT ALL ON produtos TO authenticated;
GRANT ALL ON categorias TO authenticated;

-- ============================================
-- PARTE 6: ÍNDICES PARA PERFORMANCE
-- ============================================

CREATE INDEX IF NOT EXISTS idx_profiles_empresa_id ON profiles(empresa_id);
CREATE INDEX IF NOT EXISTS idx_profiles_email ON profiles(email);
CREATE INDEX IF NOT EXISTS idx_empresas_current_plan_id ON empresas(current_plan_id);
CREATE INDEX IF NOT EXISTS idx_subscriptions_empresa_id ON subscriptions(empresa_id);
CREATE INDEX IF NOT EXISTS idx_subscriptions_plan_id ON subscriptions(plan_id);
CREATE INDEX IF NOT EXISTS idx_produtos_empresa_id ON produtos(empresa_id);
CREATE INDEX IF NOT EXISTS idx_categorias_empresa_id ON categorias(empresa_id);

-- ============================================
-- PARTE 7: FUNÇÃO PARA VERIFICAR LIMITES DO PLANO
-- ============================================

CREATE OR REPLACE FUNCTION public.check_plan_limits(
  empresa_uuid uuid,
  limit_type text
)
RETURNS jsonb AS $$
DECLARE
  v_current_count integer;
  v_max_limit integer;
  v_plan_id uuid;
  v_allowed boolean;
  v_reason text;
BEGIN
  -- Busca o plano atual da empresa
  SELECT current_plan_id INTO v_plan_id
  FROM public.empresas
  WHERE id = empresa_uuid;
  
  IF v_plan_id IS NULL THEN
    -- Se não tem plano, assumir plano free
    SELECT id INTO v_plan_id
    FROM public.plans
    WHERE type = 'free'
    LIMIT 1;
  END IF;
  
  -- Verificar tipo de limite
  IF limit_type = 'products' THEN
    -- Contar produtos atuais da empresa
    SELECT COUNT(*) INTO v_current_count
    FROM public.produtos
    WHERE empresa_id = empresa_uuid;
    
    -- Buscar limite máximo do plano
    SELECT max_products INTO v_max_limit
    FROM public.plans
    WHERE id = v_plan_id;
    
  ELSIF limit_type = 'users' THEN
    -- Contar usuários atuais da empresa
    SELECT COUNT(*) INTO v_current_count
    FROM public.profiles
    WHERE empresa_id = empresa_uuid;
    
    -- Buscar limite máximo do plano
    SELECT max_users INTO v_max_limit
    FROM public.plans
    WHERE id = v_plan_id;
    
  ELSE
    RETURN jsonb_build_object(
      'allowed', false,
      'reason', 'Tipo de limite inválido'
    );
  END IF;
  
  -- Verificar se ainda pode adicionar
  v_allowed := v_current_count < v_max_limit;
  
  IF NOT v_allowed THEN
    v_reason := format('Limite de %s atingido (%s/%s). Faça upgrade do plano.', 
                       limit_type, v_current_count, v_max_limit);
  END IF;
  
  RETURN jsonb_build_object(
    'allowed', v_allowed,
    'current', v_current_count,
    'max', v_max_limit,
    'reason', v_reason
  );
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE 'Erro em check_plan_limits: %', SQLERRM;
    RETURN jsonb_build_object(
      'allowed', false,
      'reason', 'Erro ao verificar limites: ' || SQLERRM
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Garantir que a função pode ser chamada por usuários autenticados
GRANT EXECUTE ON FUNCTION public.check_plan_limits(uuid, text) TO authenticated;

-- ============================================
-- FINALIZAÇÃO
-- ============================================

-- Garantir que a coluna email do profiles seja única
DO $$ 
BEGIN
    IF NOT EXISTS (
        SELECT 1 
        FROM pg_constraint 
        WHERE conname = 'profiles_email_key'
    ) THEN
        ALTER TABLE profiles ADD CONSTRAINT profiles_email_key UNIQUE (email);
    END IF;
END $$;

-- Mensagem de sucesso
DO $$
BEGIN
  RAISE NOTICE '✓ Migração completa aplicada com sucesso!';
  RAISE NOTICE '✓ Plano free criado';
  RAISE NOTICE '✓ Função handle_new_user criada';
  RAISE NOTICE '✓ Trigger on_auth_user_created criado';
  RAISE NOTICE '✓ Políticas RLS configuradas';
  RAISE NOTICE '✓ Sistema pronto para registro de usuários';
END $$;
