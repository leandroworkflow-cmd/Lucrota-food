-- Brokê: 5 lojas de DEMONSTRAÇÃO com cardápio, logo e capa. Rode no SQL Editor do Supabase (é seguro repetir).
--
-- ANTES DE RODAR: troque o número em "whatsapp_demo" (logo abaixo) pelo SEU WhatsApp, no formato 55 + DDD + número.
-- Assim, qualquer pedido feito nessas lojas chega para você e não para um desconhecido.
--
-- Como funciona: o app permite uma loja por dono, então o script cria um dono de demonstração para cada loja
-- (e-mail do tipo sabor-da-vila@demo.brokeap.invalid, sem senha, que não consegue entrar no painel).
-- Se o comando de criar usuário der erro no seu projeto, crie os 5 e-mails à mão em
-- Authentication > Users > Add user (marque "Auto Confirm User") e rode de novo: o script reaproveita quem já existe.
--
-- Fotos: vêm do GitHub (pasta lojas/ do repositório Lucrota-food, que precisa estar público).

do $$
declare
  whatsapp_demo text := '55XXXXXXXXXXX';   -- <<< TROQUE PELO SEU NÚMERO (ex.: 5531999990000)
  base text := 'https://raw.githubusercontent.com/leandroworkflow-cmd/Lucrota-food/main/lojas/';
  l record;
  uid uuid;
begin
  if whatsapp_demo !~ '^55[0-9]{10,11}$' then
    raise exception 'Troque whatsapp_demo pelo seu número: 55 + DDD + número (ex.: 5531999990000).';
  end if;

  for l in
    select * from (values
    ('sabor-da-vila', 'Sabor da Vila', 'Comida caseira feita todo dia: pratos feitos, feijoada e marmitas executivas.', 'Marmitas', 6, 20, '30-45 min'),
    ('acai-da-mata', 'Açaí da Mata', 'Açaí cremoso com frutas frescas e complementos, nos tamanhos de 300 ml a 1 litro.', 'Açaí', 5, 15, '20-35 min'),
    ('brasa-burger-house', 'Brasa Burger House', 'Hambúrguer na brasa, do jeito certo. Blend artesanal, porções e milkshakes.', 'Lanches', 7, 25, '30-45 min'),
    ('forno-nobre-pizzaria', 'Forno Nobre Pizzaria', 'Massa leve e fermentação lenta. Pizzas grandes salgadas e doces.', 'Pizza', 8, 40, '40-60 min'),
    ('doce-encanto-confeitaria', 'Doce Encanto Confeitaria', 'Bolos, tortas, brigadeiros gourmet e cafés especiais, feitos todos os dias.', 'Doces', 5, 10, '20-35 min')
    ) as t(slug, nome, descricao, categoria, taxa, minimo, tempo)
  loop
    select id into uid from auth.users where lower(email) = l.slug || '@demo.brokeap.invalid';
    if uid is null then
      uid := gen_random_uuid();
      insert into auth.users
        (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
         raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
      values
        (uid, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
         l.slug || '@demo.brokeap.invalid', '', now(),
         '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now());
    end if;

    insert into public.dl_lojas
      (dono_id, nome, slug, descricao, categoria, whatsapp, taxa_entrega, pedido_minimo, tempo_estimado,
       aberta, ativa, comissao_pct, logo_url, capa_url)
    values
      (uid, l.nome, l.slug, l.descricao, l.categoria, whatsapp_demo, l.taxa, l.minimo, l.tempo,
       true, true, 10, base || l.slug || '/logo.png', base || l.slug || '/banner.png')
    on conflict (slug) do update set
      nome = excluded.nome, descricao = excluded.descricao, categoria = excluded.categoria,
      whatsapp = excluded.whatsapp, taxa_entrega = excluded.taxa_entrega,
      pedido_minimo = excluded.pedido_minimo, tempo_estimado = excluded.tempo_estimado,
      aberta = true, ativa = true, logo_url = excluded.logo_url, capa_url = excluded.capa_url;
  end loop;
end $$;

-- Cardápios: apaga e recria os itens dessas 5 lojas (por isso é seguro repetir).
delete from public.dl_produtos
where loja_id in (select id from public.dl_lojas where slug in ('sabor-da-vila', 'acai-da-mata', 'brasa-burger-house', 'forno-nobre-pizzaria', 'doce-encanto-confeitaria'));

insert into public.dl_produtos (loja_id, categoria, nome, descricao, preco, ordem, imagem_url)
select l.id, p.categoria, p.nome, p.descricao, p.preco, p.ordem,
       case when p.arq is null then null else 'https://raw.githubusercontent.com/leandroworkflow-cmd/Lucrota-food/main/lojas/' || p.slug || '/imagens/' || p.arq end
from (values
    ('sabor-da-vila', 'Pratos feitos', 'Prato Feito Bife Grelhado', 'Bife grelhado, arroz, feijão, batata frita e salada', 25.90, 1, '01-pf-bife.jpg'),
    ('sabor-da-vila', 'Pratos feitos', 'Prato Feito Frango Grelhado', 'Filé de frango, arroz, feijão, farofa e salada', 23.90, 2, '02-pf-frango.jpg'),
    ('sabor-da-vila', 'Especiais', 'Feijoada Completa (individual)', 'Feijão preto, carnes, arroz, couve, farofa e laranja', 34.90, 3, '03-feijoada.jpg'),
    ('sabor-da-vila', 'Especiais', 'Parmegiana de Frango', 'Frango à parmegiana, arroz, batata frita e salada', 29.90, 4, '04-parmegiana.jpg'),
    ('sabor-da-vila', 'Marmitas', 'Marmita Executiva Tilápia', 'Filé de tilápia, arroz, purê e legumes', 27.90, 5, '05-tilapia.jpg'),
    ('acai-da-mata', 'Copos de açaí', 'Açaí Tropical 500 ml', 'Açaí cremoso com morango, banana e granola', 22.90, 1, '01-acai-500ml.jpg'),
    ('acai-da-mata', 'Copos de açaí', 'Açaí 300 ml', 'Açaí com banana e leite em pó', 15.90, 2, '02-acai-300ml.jpg'),
    ('acai-da-mata', 'Copos de açaí', 'Açaí 700 ml Completo', 'Açaí com 4 acompanhamentos à escolha', 32.90, 3, '03-acai-700ml.jpg'),
    ('acai-da-mata', 'Smoothies', 'Smoothie de Açaí com Guaraná', 'Açaí batido com guaraná natural, 400 ml', 17.90, 4, '04-smoothie-guarana.jpg'),
    ('acai-da-mata', 'Para dividir', 'Barca de Açaí 1 L', 'Açaí 1 litro com frutas e complementos', 44.90, 5, '05-barca-1l.jpg'),
    ('brasa-burger-house', 'Hambúrgueres', 'Burger Clássico', 'Pão brioche, blend 160 g, queijo, alface e tomate', 28.90, 1, '01-burger-classico.jpg'),
    ('brasa-burger-house', 'Hambúrgueres', 'Cheddar Bacon', 'Blend 160 g, cheddar cremoso e bacon crocante', 33.90, 2, null),
    ('brasa-burger-house', 'Hambúrgueres', 'Duplo Smash', 'Dois smashes 90 g, queijo prato e molho da casa', 36.90, 3, '03-duplo-smash.jpg'),
    ('brasa-burger-house', 'Porções', 'Batata Frita com Cheddar e Bacon', 'Porção para dividir, 400 g', 24.90, 4, null),
    ('brasa-burger-house', 'Milkshakes', 'Milkshake de Chocolate 400 ml', 'Sorvete de creme com calda de chocolate', 19.90, 5, null),
    ('forno-nobre-pizzaria', 'Pizzas salgadas', 'Pizza Margherita (grande, 8 fatias)', 'Molho, mussarela, tomate e manjericão', 49.90, 1, '01-margherita.jpg'),
    ('forno-nobre-pizzaria', 'Pizzas salgadas', 'Pizza Calabresa (grande)', 'Calabresa, cebola e azeitonas', 52.90, 2, '02-calabresa.jpg'),
    ('forno-nobre-pizzaria', 'Pizzas salgadas', 'Pizza Frango com Catupiry (grande)', 'Frango desfiado e catupiry', 56.90, 3, '03-frango-catupiry.jpg'),
    ('forno-nobre-pizzaria', 'Pizzas salgadas', 'Pizza Quatro Queijos (grande)', 'Mussarela, provolone, parmesão e gorgonzola', 59.90, 4, null),
    ('forno-nobre-pizzaria', 'Pizzas doces', 'Pizza Doce de Chocolate (média)', 'Chocolate ao leite com granulado', 42.90, 5, '05-doce-chocolate.jpg'),
    ('doce-encanto-confeitaria', 'Bolos e tortas', 'Fatia de Bolo de Cenoura com Chocolate', 'Cobertura de brigadeiro cremoso', 12.90, 1, '01-bolo-cenoura.jpg'),
    ('doce-encanto-confeitaria', 'Bolos e tortas', 'Torta de Limão (fatia)', 'Base crocante, creme de limão e merengue', 14.90, 2, '02-torta-limao.jpg'),
    ('doce-encanto-confeitaria', 'Doces', 'Brigadeiro Gourmet (unidade)', 'Chocolate belga, 25 g', 4.50, 3, '03-brigadeiro.jpg'),
    ('doce-encanto-confeitaria', 'Salgados', 'Pão de Queijo (6 unidades)', 'Quentinho, receita mineira', 9.90, 4, '04-pao-de-queijo.jpg'),
    ('doce-encanto-confeitaria', 'Cafés', 'Café Cappuccino 300 ml', 'Espresso, leite vaporizado e canela', 10.90, 5, null)
) as p(slug, categoria, nome, descricao, preco, ordem, arq)
join public.dl_lojas l on l.slug = p.slug;

-- Conferir:
--   select nome, slug, ativa, aberta, (select count(*) from public.dl_produtos x where x.loja_id = l.id) as itens
--   from public.dl_lojas l where slug in ('sabor-da-vila', 'acai-da-mata', 'brasa-burger-house', 'forno-nobre-pizzaria', 'doce-encanto-confeitaria');

-- Para REMOVER as lojas de demonstração antes de abrir ao público (apaga também os cardápios e os donos de demonstração):
--   delete from auth.users where email like '%@demo.brokeap.invalid';
