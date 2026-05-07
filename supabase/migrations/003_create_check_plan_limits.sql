-- Migration: Create check_plan_limits function
-- Description: Função para verificar se a empresa pode adicionar mais produtos/usuários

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
  
  IF v_plan_id IS NULL THEN
    RETURN jsonb_build_object(
      'allowed', false,
      'reason', 'Nenhum plano encontrado. Entre em contato com o suporte.'
    );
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
                       CASE 
                         WHEN limit_type = 'products' THEN 'produtos'
                         WHEN limit_type = 'users' THEN 'usuários'
                         ELSE limit_type
                       END,
                       v_current_count, v_max_limit);
  ELSE
    v_reason := NULL;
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

-- Mensagem de sucesso
DO $$
BEGIN
  RAISE NOTICE '✓ Função check_plan_limits criada com sucesso!';
END $$;
