# Исходные данные

[Retailrocket Recommender System Dataset](https://www.kaggle.com/datasets/retailrocket/ecommerce-dataset) — исходный журнал событий, история свойств товаров и дерево категорий.

Скачайте архив с Kaggle и распакуйте в эту папку:

| Файл | Содержание |
|---|---|
| `events.csv` | Просмотры, добавления в корзину и покупки |
| `category_tree.csv` | Дерево категорий |
| `item_properties_part1.csv` | История свойств товаров, часть 1 |
| `item_properties_part2.csv` | История свойств товаров, часть 2 |

Можно скачать и распаковать архив через Kaggle CLI из корня проекта:

```bash
kaggle datasets download retailrocket/ecommerce-dataset -p data/raw --unzip
```

Исходные CSV не хранятся в истории Git из-за размера. Готовые выгрузки находятся в [data/processed](../processed/).

Автор датасета — Retailrocket. Лицензия данных: [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).
