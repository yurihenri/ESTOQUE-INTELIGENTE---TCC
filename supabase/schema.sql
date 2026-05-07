-- Enum para tipos de plano
CREATE TYPE IF NOT EXISTS plan_type AS ENUM ('free', 'pro');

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

-- Inserir plano free padrão se não existir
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

-- Função para criar empresa, perfil e subscription automaticamente quando um usuário é criado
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
  );
  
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

-- Trigger para criar empresa, perfil e subscription automaticamente quando um usuário é criado
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Função exemplo (ajuste conforme necessidade):
-- CREATE FUNCTION check_plan_limits(empresa_uuid uuid, limit_type text) RETURNS jsonb AS $$ ... $$ LANGUAGE plpgsql;

-- Observação: Ajuste os tipos de dados e defaults conforme sua necessidade e o padrão do Supabase.
