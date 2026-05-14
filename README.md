
# cocoscrub_ecostore

A new Flutter project for the COCOSCRUB Ecostore (UI-first).

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:


For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Backend Schema (MySQL)

Create these tables in `cocoscrub_db` to support Categories and Products. Align API to accept/return JSON as shown.

### Table: categories
```
CREATE TABLE categories (
	id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
	name VARCHAR(120) NOT NULL UNIQUE,
	icon VARCHAR(64) NULL,
	created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	updated_at TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP
);
```

### Table: products
```
CREATE TABLE products (
	id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
	name VARCHAR(160) NOT NULL,
	category_id INT UNSIGNED NOT NULL,
	price DECIMAL(10,2) NOT NULL,
	unit VARCHAR(32) NOT NULL DEFAULT 'kg',
	stock INT NOT NULL DEFAULT 0,
	description TEXT NULL,
	is_active TINYINT(1) NOT NULL DEFAULT 1,
	created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	updated_at TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
	CONSTRAINT fk_products_categories FOREIGN KEY (category_id)
		REFERENCES categories(id) ON DELETE RESTRICT ON UPDATE CASCADE
);
```

## REST API Contract

Base URL comes from `ServerConfig.getBaseUrl()`.

- GET `/categories`
	- Response: `[{"id":1,"name":"Vegetables","icon":"eco"}, ...]`

- POST `/categories`
	- Request: `{ "name": "Fruits", "icon": "apple" }`
	- Response: `201 Created` with body `{ "id": 2 }` or `200 OK`

- GET `/products?category_id=<id>`
	- Response: `[{"id":10,"name":"Fresh Tomatoes","price":80.00,"unit":"kg","stock":50}, ...]`

- POST `/products`
	- Request: `{ "name": "Fresh Tomatoes", "category_id": 1, "price": 80.00, "unit": "kg", "stock": 50, "description": "..." }`
	- Response: `201 Created` with body `{ "id": 10 }`

Notes:
- Use JSON; Content-Type: `application/json`.
- Return minimal fields required by app; expand as needed.
