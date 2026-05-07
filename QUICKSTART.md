# 🚀 Guia de Início Rápido - Hoppe Estoque Inteligente Pro

Este guia mostra como configurar o projeto **do zero** em menos de 10 minutos.

## 📋 Pré-requisitos

- [ ] Node.js 18+ instalado
- [ ] Conta no Supabase (gratuita)
- [ ] Git instalado

---

## 🎯 Passo a Passo Rápido

### 1. Configurar o Supabase (5 minutos)

#### 1.1 Criar Projeto
1. Acesse [supabase.com](https://supabase.com)
2. Clique em **New Project**
3. Preencha os dados e aguarde a criação

#### 1.2 Executar Migração
1. No Supabase, vá em **SQL Editor**
2. Clique em **New Query**
3. Abra o arquivo `supabase/migrations/000_complete_setup.sql` deste projeto
4. Copie **TODO** o conteúdo
5. Cole no SQL Editor
6. Clique em **Run** (ou Ctrl+Enter)
7. Aguarde até ver: "✓ Sistema pronto para registro de usuários"

#### 1.3 Copiar Credenciais
1. Vá em **Settings > API**
2. Copie:
   - **Project URL**
   - **anon/public key**

### 2. Configurar o Projeto (3 minutos)

#### 2.1 Clonar e Instalar
```bash
# Clone o repositório
git clone <seu-repositorio>
cd hoppe-estoque-inteligente-pro-main

# Instale as dependências
npm install
```

#### 2.2 Configurar Variáveis de Ambiente
Crie um arquivo `.env` na raiz do projeto:

```env
VITE_SUPABASE_URL=https://seu-projeto.supabase.co
VITE_SUPABASE_ANON_KEY=sua-chave-anon-key-aqui
```

#### 2.3 Iniciar o Projeto
```bash
npm run dev
```

Acesse: `http://localhost:5173`

### 3. Testar (2 minutos)

#### 3.1 Criar Primeira Conta
1. Clique em **Criar Conta**
2. Preencha:
   - Nome completo
   - Nome da empresa
   - Email
   - Senha (mínimo 6 caracteres)
3. Clique em **Criar Conta**

#### 3.2 Verificar no Supabase
1. Vá em **Table Editor**
2. Verifique:
   - `empresas` - Deve ter 1 registro
   - `profiles` - Deve ter 1 registro
   - `subscriptions` - Deve ter 1 registro

✅ **Pronto! Sistema configurado com sucesso!**

---

## 🎨 Primeiros Passos no Sistema

### Cadastrar Categoria
1. Vá em **Categorias**
2. Clique em **+ Nova Categoria**
3. Preencha nome e cor
4. Salve

### Cadastrar Produto
1. Vá em **Produtos**
2. Clique em **+ Novo Produto**
3. Preencha os dados
4. Selecione a categoria
5. Salve

### Ver Dashboard
1. Vá em **Dashboard**
2. Veja estatísticas:
   - Total de produtos
   - Produtos vencidos
   - Produtos próximos do vencimento
   - Valor total do estoque

---

## ⚠️ Problemas Comuns

### "Erro ao criar plano inicial"
**Solução:** Execute novamente a migração `000_complete_setup.sql`

### "Loop infinito ao cadastrar produto"
**Solução:** 
1. Verifique se a função `check_plan_limits` existe
2. Execute: `supabase/migrations/003_create_check_plan_limits.sql`

### "Empresa não criada no registro"
**Solução:**
1. Verifique se a trigger `on_auth_user_created` existe
2. Execute: `supabase/migrations/001_fix_user_registration.sql`

### Verificar se Está Tudo OK

Execute no SQL Editor do Supabase:

```sql
-- Verificação rápida
SELECT 'Plans' as tabela, COUNT(*) as total FROM plans
UNION ALL
SELECT 'Funções', COUNT(*) FROM pg_proc WHERE proname IN ('handle_new_user', 'check_plan_limits')
UNION ALL
SELECT 'Triggers', COUNT(*) FROM pg_trigger WHERE tgname = 'on_auth_user_created';
```

**Resultado esperado:**
```
Plans    | 1
Funções  | 2
Triggers | 1
```

---

## 📚 Documentação Completa

Para mais detalhes, consulte:
- `README.md` - Documentação completa
- `COMO_APLICAR_MIGRAÇÃO.md` - Guia de migrações
- `FIX_LOOP_PRODUTO.md` - Correção de loops
- `REGISTRO_EMPRESA_FIX.md` - Correção de registro

---

## 🆘 Precisa de Ajuda?

1. Leia o `README.md` completo
2. Verifique a seção **Troubleshooting**
3. Consulte os logs do Supabase em **Logs > Database Logs**
4. Verifique o console do navegador (F12)

---

**Tempo total estimado: ~10 minutos** ⏱️

Boa sorte! 🚀
