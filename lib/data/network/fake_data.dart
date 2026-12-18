// «База данных» Fake-сервера в виде JSON-строки.
// Ровно такие данные хранил бы настоящий backend. Fake-сервер при создании
// разбирает эту строку (jsonDecode) и дальше работает с данными в памяти.

const String fakeServerSeedJson = r'''
{
  "categories": [
    {"id": "coffee", "title": "Кофе", "icon": "coffee"},
    {"id": "tea", "title": "Чай и какао", "icon": "tea"},
    {"id": "cold", "title": "Холодные", "icon": "cold"},
    {"id": "dessert", "title": "Десерты", "icon": "dessert"},
    {"id": "breakfast", "title": "Завтраки", "icon": "breakfast"}
  ],

  "addons": [
    {"id": "shot", "title": "Доп. шот эспрессо", "price": 60},
    {"id": "vanilla", "title": "Сироп ваниль", "price": 40},
    {"id": "caramel", "title": "Сироп карамель", "price": 40},
    {"id": "oat", "title": "Овсяное молоко", "price": 70},
    {"id": "cream", "title": "Взбитые сливки", "price": 50},
    {"id": "honey", "title": "Мёд", "price": 30},
    {"id": "ice", "title": "Больше льда", "price": 0}
  ],

  "products": [
    {
      "id": 1, "title": "Эспрессо", "category": "coffee", "image": "product_1.png",
      "description": "Крепкий и насыщенный — основа всех кофейных напитков.",
      "composition": "Свежемолотый кофе арабика 100%.",
      "tag": null, "oldPrice": null,
      "sizes": [{"code": "S", "label": "30 мл", "price": 120}, {"code": "M", "label": "60 мл (двойной)", "price": 170}],
      "addonIds": ["vanilla", "caramel"]
    },
    {
      "id": 2, "title": "Капучино", "category": "coffee", "image": "product_2.png",
      "description": "Эспрессо с плотной бархатистой молочной пеной.",
      "composition": "Эспрессо, молоко 3,2%.",
      "tag": "Хит", "oldPrice": null,
      "sizes": [{"code": "S", "label": "250 мл", "price": 190}, {"code": "M", "label": "350 мл", "price": 230}, {"code": "L", "label": "450 мл", "price": 270}],
      "addonIds": ["shot", "vanilla", "caramel", "oat"]
    },
    {
      "id": 3, "title": "Латте", "category": "coffee", "image": "product_3.png",
      "description": "Мягкий кофе с большим количеством молока.",
      "composition": "Эспрессо, молоко 3,2%, тонкий слой пены.",
      "tag": null, "oldPrice": null,
      "sizes": [{"code": "S", "label": "250 мл", "price": 200}, {"code": "M", "label": "350 мл", "price": 240}, {"code": "L", "label": "450 мл", "price": 280}],
      "addonIds": ["shot", "vanilla", "caramel", "oat"]
    },
    {
      "id": 4, "title": "Раф", "category": "coffee", "image": "product_4.png",
      "description": "Сливочный раф — новинка сезона.",
      "composition": "Эспрессо, сливки 10%, ванильный сахар.",
      "tag": "Новинка", "oldPrice": 290,
      "sizes": [{"code": "M", "label": "350 мл", "price": 260}, {"code": "L", "label": "450 мл", "price": 310}],
      "addonIds": ["shot", "cream"]
    },
    {
      "id": 5, "title": "Матча-латте", "category": "tea", "image": "product_5.png",
      "description": "Японский зелёный чай матча с молоком.",
      "composition": "Матча, молоко 3,2%, сироп агавы.",
      "tag": null, "oldPrice": null,
      "sizes": [{"code": "M", "label": "350 мл", "price": 260}, {"code": "L", "label": "450 мл", "price": 300}],
      "addonIds": ["oat", "vanilla", "honey"]
    },
    {
      "id": 6, "title": "Облепиховый чай", "category": "tea", "image": "product_6.png",
      "description": "Согревающий чай с облепихой, апельсином и мёдом.",
      "composition": "Облепиха, апельсин, мёд, чёрный чай.",
      "tag": null, "oldPrice": null,
      "sizes": [{"code": "M", "label": "400 мл", "price": 220}, {"code": "L", "label": "800 мл (чайник)", "price": 390}],
      "addonIds": ["honey"]
    },
    {
      "id": 7, "title": "Горячий шоколад", "category": "tea", "image": "product_7.png",
      "description": "Густой шоколадный напиток на молоке.",
      "composition": "Бельгийский шоколад 54%, молоко.",
      "tag": null, "oldPrice": null,
      "sizes": [{"code": "S", "label": "250 мл", "price": 230}, {"code": "M", "label": "350 мл", "price": 270}],
      "addonIds": ["cream", "oat", "caramel"]
    },
    {
      "id": 8, "title": "Айс-латте", "category": "cold", "image": "product_8.png",
      "description": "Холодный латте со льдом — спасение в жару.",
      "composition": "Эспрессо, холодное молоко, лёд.",
      "tag": null, "oldPrice": null,
      "sizes": [{"code": "M", "label": "350 мл", "price": 240}, {"code": "L", "label": "450 мл", "price": 280}],
      "addonIds": ["shot", "vanilla", "caramel", "oat", "ice"]
    },
    {
      "id": 9, "title": "Лимонад цитрусовый", "category": "cold", "image": "product_9.png",
      "description": "Освежающий домашний лимонад с лаймом и мятой.",
      "composition": "Лимон, лайм, мята, тростниковый сахар, газированная вода.",
      "tag": null, "oldPrice": null,
      "sizes": [{"code": "M", "label": "400 мл", "price": 210}, {"code": "L", "label": "1 л (кувшин)", "price": 450}],
      "addonIds": ["ice"]
    },
    {
      "id": 10, "title": "Мохито безалкогольный", "category": "cold", "image": "product_10.png",
      "description": "Лайм, мята и лёд — классика без алкоголя.",
      "composition": "Лайм, мята, сахарный сироп, содовая, лёд.",
      "tag": null, "oldPrice": null,
      "sizes": [{"code": "M", "label": "400 мл", "price": 230}],
      "addonIds": ["ice"]
    },
    {
      "id": 11, "title": "Чизкейк Нью-Йорк", "category": "dessert", "image": "product_11.png",
      "description": "Нежный сливочный чизкейк на песочной основе.",
      "composition": "Сливочный сыр, сливки, яйца, печенье, сливочное масло.",
      "tag": "Хит", "oldPrice": null,
      "sizes": [{"code": "one", "label": "1 кусочек", "price": 290}]
    },
    {
      "id": 12, "title": "Маффин шоколадный", "category": "dessert", "image": "product_12.png",
      "description": "Влажный маффин с кусочками шоколада.",
      "composition": "Мука, какао, шоколад, яйца, молоко, сахар.",
      "tag": null, "oldPrice": null,
      "sizes": [{"code": "one", "label": "1 шт.", "price": 160}]
    },
    {
      "id": 13, "title": "Пончик с глазурью", "category": "dessert", "image": "product_13.png",
      "description": "Воздушный пончик с глазурью.",
      "composition": "Дрожжевое тесто, сахарная глазурь.",
      "tag": null, "oldPrice": 140,
      "sizes": [{"code": "one", "label": "1 шт.", "price": 110}]
    },
    {
      "id": 14, "title": "Овсяное печенье", "category": "dessert", "image": "product_14.png",
      "description": "Хрустящее снаружи и мягкое внутри.",
      "composition": "Овсяные хлопья, мука, изюм, сахар, масло.",
      "tag": null, "oldPrice": null,
      "sizes": [{"code": "one", "label": "1 шт.", "price": 90}]
    },
    {
      "id": 15, "title": "Круассан классический", "category": "breakfast", "image": "product_15.png",
      "description": "Слоёный круассан на сливочном масле.",
      "composition": "Мука, сливочное масло 82%, дрожжи.",
      "tag": null, "oldPrice": null,
      "sizes": [{"code": "one", "label": "1 шт.", "price": 150}]
    },
    {
      "id": 16, "title": "Сэндвич с индейкой", "category": "breakfast", "image": "product_16.png",
      "description": "Цельнозерновой хлеб, индейка, сыр и свежие овощи.",
      "composition": "Хлеб, индейка, сыр, томат, салат, соус.",
      "tag": null, "oldPrice": null,
      "sizes": [{"code": "one", "label": "1 шт.", "price": 320}]
    },
    {
      "id": 17, "title": "Сырники со сметаной", "category": "breakfast", "image": "product_17.png",
      "description": "Румяные сырники — лучший завтрак до 11:00.",
      "composition": "Творог, яйцо, мука, сметана, ягодный соус.",
      "tag": "Новинка", "oldPrice": null,
      "sizes": [{"code": "one", "label": "3 шт.", "price": 340}]
    }
  ],

  "promos": [
    {"id": 1, "title": "−10% на весь заказ", "subtitle": "Нажмите, чтобы применить код COFFEE10", "image": "promo_1.png", "promoCode": "COFFEE10", "productId": null},
    {"id": 2, "title": "Неделя матчи", "subtitle": "Попробуйте матча-латте", "image": "promo_2.png", "promoCode": null, "productId": 5},
    {"id": 3, "title": "−100 ₽ к завтраку", "subtitle": "Код WELCOME при заказе от 500 ₽", "image": "promo_3.png", "promoCode": "WELCOME", "productId": null}
  ],

  "promoCodes": [
    {"code": "COFFEE10", "description": "Скидка 10% на весь заказ", "percent": 10, "amount": null, "minTotal": 0},
    {"code": "WELCOME", "description": "Скидка 100 ₽ при заказе от 500 ₽", "percent": null, "amount": 100, "minTotal": 500}
  ]
}
''';
