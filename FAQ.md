# ❓ FAQ - Perguntas Frequentes

## 📋 Índice

- [Configuração Inicial](#configuração-inicial)
- [Autenticação e Usuários](#autenticação-e-usuários)
- [Empresas e Planos](#empresas-e-planos)
- [Produtos e Estoque](#produtos-e-estoque)
- [Erros Comuns](#erros-comuns)
- [Performance](#performance)
- [Segurança](#segurança)

---

## Configuração Inicial

### Q: Qual a ordem correta para configurar o projeto?

**A:** Siga esta ordem:
1. Criar projeto no Supabase
2. Executar migração `000_complete_setup.sql`
3. Verificar se tudo foi criado corretamente
4. Clonar repositório e instalar dependências
5. Configurar `.env` com credenciais do Supabase
6. Rodar `npm run dev`

### Q: Preciso executar todas as migrações ou só a `000_complete_setup.sql`?

**A:** Se você está criando o banco **do zero**, execute apenas `000_complete_setup.sql`. Ela já contém tudo.

As outras migrações (`001`, `002`, `003`) são apenas para correções específicas ou se você já tem um banco parcialmente configurado.

### Q: Como sei se a migração foi executada com sucesso?

**A:** Execute o script de verificação:
```sql
SELECT 'Plans' as tabela, COUNT(*) FROM plans
UNION ALL
SELECT 'Funções', COUNT(*) FROM pg_proc WHERE proname IN ('handle_new_user', 'check_plan_limits')
UNION ALL
SELECT 'Triggers', COUNT(*) FROM pg_trigger WHERE tgname = 'on_auth_user_created';
```

Deve retornar: Plans=1, Funções=2, Triggers=1

---

## Autenticação e Usuários

### Q: Por que preciso confirmar o email?

**A:** É uma configuração de segurança do Supabase. Você pode desabilitar em:
**Authentication > Settings > Email Auth** → Desmarque "Enable Email Confirmations"

### Q: Não recebi o email de confirmação, o que fazer?

**A:** 
1. Verifique spam/lixeira
2. Vá em **Authentication > Users** no Supabase
3. Encontre o usuário e clique em **Confirm Email**
4. Ou desabilite a confirmação de email (veja pergunta anterior)

### Q: Como resetar a senha de um usuário?

**A:** 
No Supabase Dashboard:
1. Vá em **Authentication > Users**
2. Encontre o usuário
3. Clique nos 3 pontos → **Send Password Reset**

### Q: Posso ter múltiplos usuários na mesma empresa?

**A:** Sim! O plano Pro permite usuários ilimitados. O plano Free permite apenas 1 usuário.

### Q: Como adicionar um usuário a uma empresa existente?

**A:** Atualmente, você precisa criar um novo usuário e manualmente vincular à empresa:
```sql
UPDATE profiles 
SET empresa_id = 'uuid-da-empresa'
WHERE email = 'novo-usuario@email.com';
```

---

## Empresas e Planos

### Q: Toda empresa começa com qual plano?

**A:** Toda empresa começa automaticamente com o **Plano Free** (100 produtos, 1 usuário).

### Q: Como fazer upgrade para o Plano Pro?

**A:** Atualmente, é manual via SQL:
```sql
UPDATE empresas
SET current_plan_id = (SELECT id FROM plans WHERE type = 'pro')
WHERE id = 'uuid-da-empresa';
```

**Nota:** Integração com Stripe/pagamento será implementada futuramente.

### Q: O que acontece se eu ultrapassar o limite do plano?

**A:** O sistema bloqueia a adição de novos produtos/usuários e exibe uma mensagem para fazer upgrade.

### Q: Posso criar planos personalizados?

**A:** Sim! Adicione na tabela `plans`:
```sql
INSERT INTO plans (name, type, max_products, max_users, price_brl, features)
VALUES (
  'Plano Custom',
  'pro',
  500,
  10,
  199.90,
  '{"reports": true, "exports": true}'::jsonb
);
```

### Q: Como deletar uma empresa?

**A:** 
```sql
DELETE FROM empresas WHERE id = 'uuid-da-empresa';
```
**ATENÇÃO:** Isso deleta TODOS os dados relacionados (produtos, categorias, subscriptions) por CASCADE!

---

## Produtos e Estoque

### Q: É obrigatório cadastrar a validade do produto?

**A:** Não, o campo `validade` é opcional. Mas recomendamos preencher para aproveitar os alertas de vencimento.

### Q: Como o sistema calcula produtos "próximos do vencimento"?

**A:** Produtos que vencem nos próximos 30 dias são considerados "próximos do vencimento".

### Q: Posso cadastrar produtos sem categoria?

**A:** Sim, o campo `categoria_id` é opcional (nullable).

### Q: Como exportar a lista de produtos?

**A:** Use a funcionalidade de exportação no próprio sistema ou execute:
```sql
SELECT * FROM produtos WHERE empresa_id = 'uuid-da-empresa';
```

### Q: Posso importar produtos em massa?

**A:** Sim, use INSERT múltiplo:
```sql
INSERT INTO produtos (nome, preco, quantidade, empresa_id)
VALUES 
  ('Produto 1', 10.50, 100, 'uuid-empresa'),
  ('Produto 2', 20.00, 50, 'uuid-empresa'),
  ('Produto 3', 15.75, 75, 'uuid-empresa');
```

---

## Erros Comuns

### Q: "Could not find function check_plan_limits"

**A:** A função não foi criada. Execute:
```sql
-- Conteúdo do arquivo: supabase/migrations/003_create_check_plan_limits.sql
```

### Q: "Erro 401" ao acessar tabelas

**A:** Políticas RLS não estão configuradas. Execute:
```sql
-- Conteúdo do arquivo: supabase/migrations/002_fix_rls_policies.sql
```

### Q: "Loop infinito ao cadastrar produto"

**A:** Duas causas possíveis:
1. Função `check_plan_limits` não existe (execute migração 003)
2. Bug no frontend (já corrigido, atualize o código)

### Q: "Empresa não criada no registro"

**A:** Trigger não está configurada. Execute:
```sql
-- Conteúdo do arquivo: supabase/migrations/001_fix_user_registration.sql
```

### Q: "Invalid login credentials"

**A:** Possíveis causas:
- Email não confirmado
- Senha incorreta
- Usuário não existe

Solução: Verifique em **Authentication > Users** se o usuário existe.

### Q: Erro "relation does not exist"

**A:** A tabela não foi criada. Execute a migração `000_complete_setup.sql`.

---

## Performance

### Q: O sistema está lento, o que fazer?

**A:** 
1. Verifique se os índices foram criados (veja `ADMIN_COMMANDS.md`)
2. Verifique a quantidade de registros
3. Considere adicionar mais índices nas colunas mais consultadas

### Q: Quantos produtos posso ter antes de afetar a performance?

**A:** O sistema suporta dezenas de milhares de produtos. Com os índices corretos, até 100k produtos não devem causar problemas.

### Q: Como melhorar a performance das consultas?

**A:** 
1. Use índices (já criados pela migração)
2. Evite SELECT * (selecione apenas colunas necessárias)
3. Use paginação em listas grandes
4. Use filtros sempre que possível

---

## Segurança

### Q: Meus dados estão seguros?

**A:** Sim! O sistema usa:
- **RLS (Row Level Security)** - Usuários só veem dados da própria empresa
- **Supabase Auth** - Autenticação segura
- **HTTPS** - Comunicação criptografada
- **JWT** - Tokens de sessão seguros

### Q: Outros usuários podem ver meus produtos?

**A:** Não! As políticas RLS garantem que cada empresa vê apenas seus próprios dados.

### Q: Como funciona a segurança a nível de banco?

**A:** Cada query verifica automaticamente:
```sql
WHERE empresa_id = (SELECT empresa_id FROM profiles WHERE id = auth.uid())
```

Isso garante isolamento total entre empresas.

### Q: Posso ter backups automáticos?

**A:** Sim! O Supabase faz backups automáticos. Configure em **Database > Backups**.

### Q: Como revogar acesso de um usuário?

**A:** Delete o perfil ou o usuário em **Authentication > Users**.

---

## Funcionalidades

### Q: O sistema tem modo offline?

**A:** Não no momento. Requer conexão com internet.

### Q: Posso personalizar os alertas?

**A:** Sim! Os alertas são baseados na validade dos produtos. Você pode ajustar o prazo (atualmente 30 dias).

### Q: Tem app mobile?

**A:** Não no momento. Apenas web responsivo.

### Q: Tem integração com outros sistemas?

**A:** Plano Pro terá integração API. Atualmente, é possível integrar via API do Supabase.

### Q: Posso gerar relatórios personalizados?

**A:** Sim! Use os comandos SQL em `ADMIN_COMMANDS.md` como base.

---

## Deploy e Produção

### Q: Onde hospedar o sistema?

**A:** Recomendamos:
- **Vercel** (mais fácil)
- **Netlify**
- Qualquer host que suporte aplicações Vite/React

### Q: Preciso pagar pelo Supabase?

**A:** Supabase tem plano gratuito generoso. Só precisa pagar se ultrapassar os limites.

### Q: Como configurar domínio próprio?

**A:** Veja a seção **Deploy** no README.md.

### Q: Preciso de servidor backend?

**A:** Não! O Supabase funciona como backend completo.

---

## Desenvolvimento

### Q: Como contribuir com o projeto?

**A:** 
1. Fork o repositório
2. Crie uma branch
3. Faça suas alterações
4. Envie um Pull Request

### Q: Posso usar este código comercialmente?

**A:** Verifique a licença do projeto (MIT permite uso comercial).

### Q: Como adicionar novas funcionalidades?

**A:** 
1. Entenda a estrutura em `README.md`
2. Crie componentes em `src/components/`
3. Adicione rotas em `src/pages/`
4. Use o `AuthContext` para dados do usuário

### Q: Como adicionar uma nova tabela no banco?

**A:** 
1. Crie a migração SQL
2. Adicione policies RLS
3. Configure GRANTs
4. Crie índices
5. Atualize types TypeScript em `src/types/`

---

## Suporte

### Q: Onde encontro mais documentação?

**A:** 
- `README.md` - Documentação completa
- `QUICKSTART.md` - Início rápido
- `DATABASE_DIAGRAM.md` - Diagramas do banco
- `ADMIN_COMMANDS.md` - Comandos SQL úteis

### Q: Encontrei um bug, o que fazer?

**A:** 
1. Verifique se não está em **Troubleshooting** do README
2. Verifique logs do Supabase (**Logs > Database Logs**)
3. Verifique console do navegador (F12)
4. Abra uma issue no repositório

### Q: Como solicitar uma nova funcionalidade?

**A:** Abra uma issue no repositório com a descrição detalhada.

---

**Não encontrou sua pergunta?** 

Consulte:
- 📖 [README.md](README.md) - Documentação completa
- 🚀 [QUICKSTART.md](QUICKSTART.md) - Guia rápido
- 🗄️ [DATABASE_DIAGRAM.md](DATABASE_DIAGRAM.md) - Estrutura do banco
- 🛠️ [ADMIN_COMMANDS.md](ADMIN_COMMANDS.md) - Comandos úteis
