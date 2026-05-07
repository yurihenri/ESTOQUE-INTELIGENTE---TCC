# 🔧 Correção: Loop Infinito ao Cadastrar Produto

## ❌ Problema
Ao tentar cadastrar um produto, o sistema fica em loop mostrando "Verificando limites do plano..." e gera erro 404 ao tentar chamar a função `check_plan_limits`.

## ✅ Solução Rápida

### Passo 1: Aplicar a Migração no Supabase

1. Acesse: https://app.supabase.com
2. Selecione seu projeto: **pxfoybciyandaxvlhrxb**
3. Vá em **SQL Editor**
4. Cole o código abaixo e execute:

```sql
-- Criar função para verificar limites do plano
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
```

### Passo 2: Verificar se Funcionou

Execute este comando no SQL Editor:

```sql
-- Testar a função
SELECT check_plan_limits(
  (SELECT id FROM empresas LIMIT 1),
  'products'
);
```

**Resultado esperado:** Um JSON com `allowed`, `current`, `max` e `reason`.

### Passo 3: Recarregar o Aplicativo

1. Volte para seu aplicativo
2. Recarregue a página (Ctrl+R)
3. Tente cadastrar um produto
4. Deve funcionar sem loop!

## 📋 O que Foi Corrigido

### 1. **Função `check_plan_limits` criada** ✅
   - Verifica quantos produtos/usuários a empresa tem
   - Compara com o limite do plano
   - Retorna se pode adicionar mais

### 2. **Loop infinito corrigido** ✅
   - Adicionado controle `hasChecked` para evitar verificações repetidas
   - Em caso de erro, permite adicionar (fail-safe)
   - Reset quando o modal é fechado

### 3. **Comportamento esperado**:
   - **Plano Free**: Limite de 100 produtos
   - **Plano Pro**: Limite conforme configurado
   - Ao atingir o limite: Mostra mensagem e botão para upgrade

## 🎯 Testando

1. **Cadastre um produto**: Deve funcionar normalmente
2. **Verifique no console**: Não deve haver erros 404
3. **Plano Free**: Você pode adicionar até 100 produtos

## ❓ Ainda com Problemas?

### Loop continua aparecendo?
- Limpe o cache do navegador (Ctrl+Shift+Delete)
- Recarregue a página com Ctrl+F5

### Erro "Nenhum plano encontrado"?
- Execute a migração `000_complete_setup.sql` para criar o plano free

### Erro de permissão?
- Execute o GRANT no final do script acima

---

**Arquivo da migração:** `supabase/migrations/003_create_check_plan_limits.sql`
