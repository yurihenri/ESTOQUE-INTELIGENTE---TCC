-- Migration: Fix user registration to create company automatically
-- Description: Adds trigger to create user profile and ensures company is created during registration

-- Criar função para criar empresa, perfil e subscription automaticamente quando um usuário é criado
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

-- Criar trigger para criar perfil automaticamente quando um usuário é criado
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Garantir que existe um plano free padrão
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

-- Adicionar índices para melhor performance
CREATE INDEX IF NOT EXISTS idx_profiles_empresa_id ON profiles(empresa_id);
CREATE INDEX IF NOT EXISTS idx_profiles_email ON profiles(email);
CREATE INDEX IF NOT EXISTS idx_empresas_current_plan_id ON empresas(current_plan_id);
CREATE INDEX IF NOT EXISTS idx_subscriptions_empresa_id ON subscriptions(empresa_id);
CREATE INDEX IF NOT EXISTS idx_subscriptions_plan_id ON subscriptions(plan_id);
CREATE INDEX IF NOT EXISTS idx_produtos_empresa_id ON produtos(empresa_id);
CREATE INDEX IF NOT EXISTS idx_categorias_empresa_id ON categorias(empresa_id);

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
