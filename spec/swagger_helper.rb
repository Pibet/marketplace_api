require "rails_helper"

timestamp = { type: :string, format: "date-time" }
money = { type: :string, example: "85000.00", description: "Decimal as string" }

RSpec.configure do |config|
  config.openapi_root = Rails.root.join("swagger").to_s

  config.openapi_specs = {
    "v1/swagger.yaml" => {
      openapi: "3.0.1",
      info: {
        title: "Marketplace API",
        version: "v1",
        description: "Rails API aman dengan PostgreSQL: JWT + session revocation, " \
                     "CRUD produk dengan ownership, dan order bertransaksi."
      },
      paths: {},
      servers: [{ url: "/", description: "Current API Server" }],
      components: {
        securitySchemes: {
          bearer_auth: { type: :http, scheme: :bearer, bearerFormat: "JWT" }
        },
        schemas: {
          Error: {
            type: :object,
            properties: {
              error: {
                type: :object,
                properties: {
                  code: { type: :string, example: "validation_failed" },
                  message: { type: :string, example: "Validation failed" },
                  details: { type: :object, nullable: true }
                },
                required: %w[code message]
              }
            },
            required: %w[error]
          },
          Developer: {
            type: :object,
            properties: {
              id: { type: :integer }, name: { type: :string },
              created_at: timestamp, updated_at: timestamp
            },
            required: %w[id name]
          },
          Session: {
            type: :object,
            properties: {
              id: { type: :integer }, api_developer_id: { type: :integer },
              ip_address: { type: :string, nullable: true },
              expires_at: timestamp, created_at: timestamp,
              status: { type: :string, enum: %w[active expired] }
            },
            required: %w[id api_developer_id expires_at status]
          },
          ProductInput: {
            type: :object,
            properties: {
              product: {
                type: :object,
                properties: {
                  name: { type: :string, example: "Kopi Arabika Gayo 250g" },
                  description: { type: :string, nullable: true, example: "Biji kopi sangrai" },
                  price: { type: :number, example: 85_000 },
                  stock: { type: :integer, example: 20 }
                }
              }
            },
            required: %w[product]
          },
          Product: {
            type: :object,
            properties: {
              id: { type: :integer }, api_developer_id: { type: :integer },
              name: { type: :string }, description: { type: :string, nullable: true },
              price: money, stock: { type: :integer },
              created_at: timestamp, updated_at: timestamp
            },
            required: %w[id api_developer_id name price stock]
          },
          ProductList: {
            type: :object,
            properties: {
              data: { type: :array, items: { "$ref" => "#/components/schemas/Product" } },
              meta: {
                type: :object,
                properties: {
                  page: { type: :integer }, per_page: { type: :integer }, total: { type: :integer }
                },
                required: %w[page per_page total]
              }
            },
            required: %w[data meta]
          },
          OrderInput: {
            type: :object,
            properties: {
              order: {
                type: :object,
                properties: {
                  items: {
                    type: :array,
                    items: {
                      type: :object,
                      properties: {
                        product_id: { type: :integer, example: 1 },
                        quantity: { type: :integer, example: 2 }
                      },
                      required: %w[product_id quantity]
                    }
                  }
                },
                required: %w[items]
              }
            },
            required: %w[order]
          },
          Order: {
            type: :object,
            properties: {
              id: { type: :integer }, api_developer_id: { type: :integer },
              status: { type: :string, enum: %w[placed cancelled] },
              total: money,
              items: {
                type: :array,
                items: {
                  type: :object,
                  properties: {
                    product_id: { type: :integer }, product_name: { type: :string },
                    quantity: { type: :integer }, unit_price: money, subtotal: money
                  }
                }
              },
              created_at: timestamp, updated_at: timestamp
            },
            required: %w[id status total items]
          }
        }
      }
    }
  }

  config.openapi_format = :yaml
end
