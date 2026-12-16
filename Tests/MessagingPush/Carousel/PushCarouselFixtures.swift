enum PushCarouselFixtures {
    static let all: [String: String] = [
        "card_not_object": #"""
        {
          "name": "card_not_object",
          "description": "A card entry that's a string rather than an object. Services refuses the carousel. The SDKs skip the entry and show the other two cards.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              "p-2",
              {
                "id": "p-3",
                "image": "https://cdn.example.com/carousels/card-3.png"
              }
            ]
          },
          "services_error_paths": [
            "cards[1]"
          ],
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-3"
          ],
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},\"p-2\",{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        "p-2",
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        "p-2",
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "duplicate_id_without_image": #"""
        {
          "name": "duplicate_id_without_image",
          "description": "Two cards share an id, and the second has no image. The SDKs check ids on every card before they skip any, so they show the fallback.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png"
              },
              {
                "id": "p-2",
                "title": "No image"
              }
            ]
          },
          "services_error_paths": [
            "cards[2].id",
            "cards[2].image"
          ],
          "sdk_expect": "fallback",
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"},{\"id\":\"p-2\",\"title\":\"No image\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        },
                        {
                          "id": "p-2",
                          "title": "No image"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        },
                        {
                          "id": "p-2",
                          "title": "No image"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "duplicate_ids": #"""
        {
          "name": "duplicate_ids",
          "description": "Two cards share an id.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-2.png"
              }
            ]
          },
          "services_error_paths": [
            "cards[1].id"
          ],
          "sdk_expect": "fallback",
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "eleven_cards": #"""
        {
          "name": "eleven_cards",
          "description": "More cards than the SDKs accept.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png"
              },
              {
                "id": "p-3",
                "image": "https://cdn.example.com/carousels/card-3.png"
              },
              {
                "id": "p-4",
                "image": "https://cdn.example.com/carousels/card-4.png"
              },
              {
                "id": "p-5",
                "image": "https://cdn.example.com/carousels/card-5.png"
              },
              {
                "id": "p-6",
                "image": "https://cdn.example.com/carousels/card-6.png"
              },
              {
                "id": "p-7",
                "image": "https://cdn.example.com/carousels/card-7.png"
              },
              {
                "id": "p-8",
                "image": "https://cdn.example.com/carousels/card-8.png"
              },
              {
                "id": "p-9",
                "image": "https://cdn.example.com/carousels/card-9.png"
              },
              {
                "id": "p-10",
                "image": "https://cdn.example.com/carousels/card-10.png"
              },
              {
                "id": "p-11",
                "image": "https://cdn.example.com/carousels/card-11.png"
              }
            ]
          },
          "services_error_paths": [
            "cards"
          ],
          "sdk_expect": "fallback",
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\"},{\"id\":\"p-4\",\"image\":\"https://cdn.example.com/carousels/card-4.png\"},{\"id\":\"p-5\",\"image\":\"https://cdn.example.com/carousels/card-5.png\"},{\"id\":\"p-6\",\"image\":\"https://cdn.example.com/carousels/card-6.png\"},{\"id\":\"p-7\",\"image\":\"https://cdn.example.com/carousels/card-7.png\"},{\"id\":\"p-8\",\"image\":\"https://cdn.example.com/carousels/card-8.png\"},{\"id\":\"p-9\",\"image\":\"https://cdn.example.com/carousels/card-9.png\"},{\"id\":\"p-10\",\"image\":\"https://cdn.example.com/carousels/card-10.png\"},{\"id\":\"p-11\",\"image\":\"https://cdn.example.com/carousels/card-11.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png"
                        },
                        {
                          "id": "p-6",
                          "image": "https://cdn.example.com/carousels/card-6.png"
                        },
                        {
                          "id": "p-7",
                          "image": "https://cdn.example.com/carousels/card-7.png"
                        },
                        {
                          "id": "p-8",
                          "image": "https://cdn.example.com/carousels/card-8.png"
                        },
                        {
                          "id": "p-9",
                          "image": "https://cdn.example.com/carousels/card-9.png"
                        },
                        {
                          "id": "p-10",
                          "image": "https://cdn.example.com/carousels/card-10.png"
                        },
                        {
                          "id": "p-11",
                          "image": "https://cdn.example.com/carousels/card-11.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png"
                        },
                        {
                          "id": "p-6",
                          "image": "https://cdn.example.com/carousels/card-6.png"
                        },
                        {
                          "id": "p-7",
                          "image": "https://cdn.example.com/carousels/card-7.png"
                        },
                        {
                          "id": "p-8",
                          "image": "https://cdn.example.com/carousels/card-8.png"
                        },
                        {
                          "id": "p-9",
                          "image": "https://cdn.example.com/carousels/card-9.png"
                        },
                        {
                          "id": "p-10",
                          "image": "https://cdn.example.com/carousels/card-10.png"
                        },
                        {
                          "id": "p-11",
                          "image": "https://cdn.example.com/carousels/card-11.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "empty_id": #"""
        {
          "name": "empty_id",
          "description": "A card with an empty id.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png"
              }
            ]
          },
          "services_error_paths": [
            "cards[0].id"
          ],
          "sdk_expect": "fallback",
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "http_image": #"""
        {
          "name": "http_image",
          "description": "Services requires https images. The SDKs don't check an image's scheme, so they keep the card until its image loads, which an http image does only where the platform allows it. Where it doesn't, one card is left and the SDK shows the fallback.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "http://cdn.example.com/carousels/card-2.png"
              }
            ]
          },
          "services_error_paths": [
            "cards[1].image"
          ],
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2"
          ],
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"http://cdn.example.com/carousels/card-2.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "http://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "http://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "id_too_long": #"""
        {
          "name": "id_too_long",
          "description": "Services allows ids of at most 32 characters. The SDKs don't check an id's length, so they show both cards.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
                "image": "https://cdn.example.com/carousels/card-2.png"
              }
            ]
          },
          "services_error_paths": [
            "cards[1].id"
          ],
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
          ],
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "id_with_capitals": #"""
        {
          "name": "id_with_capitals",
          "description": "Services allows only a-z, 0-9, _ and - in an id. The SDKs don't check an id's format, so they show both cards.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "Card-2",
                "image": "https://cdn.example.com/carousels/card-2.png"
              }
            ]
          },
          "services_error_paths": [
            "cards[1].id"
          ],
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "Card-2"
          ],
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"Card-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "Card-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "Card-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "image_blank": #"""
        {
          "name": "image_blank",
          "description": "A card image of spaces alone. Services trims it and refuses the carousel for a missing image. The SDKs skip that card and show the other two.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "   "
              },
              {
                "id": "p-3",
                "image": "https://cdn.example.com/carousels/card-3.png"
              }
            ]
          },
          "services_error_paths": [
            "cards[1].image"
          ],
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-3"
          ],
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"   \"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "   "
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "   "
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "image_number": #"""
        {
          "name": "image_number",
          "description": "A card image that's a number rather than a string. Services refuses a field of the wrong type. The SDKs skip that card and show the other two.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": 7
              },
              {
                "id": "p-3",
                "image": "https://cdn.example.com/carousels/card-3.png"
              }
            ]
          },
          "services_error_paths": [
            "cards[1].image"
          ],
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-3"
          ],
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":7},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": 7
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": 7
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "image_with_space": #"""
        {
          "name": "image_with_space",
          "description": "An image with a space, which iOS 15 and 16 can't read as written. Services sends it percent-encoded. On iOS 15 and 16 an unencoded image fails to load, which a fixture can't show.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/summer sale.png"
              }
            ]
          },
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2"
          ],
          "routes": {
            "android_fcm": {
              "expect": "carousel",
              "size": 523,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/summer%20sale.png\"}]}",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/summer%20sale.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "carousel",
              "size": 576,
              "request": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/summer%20sale.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/summer%20sale.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "carousel",
              "size": 806,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "carousel": {
                            "v": 1,
                            "cards": [
                              {
                                "id": "p-1",
                                "image": "https://cdn.example.com/carousels/card-1.png"
                              },
                              {
                                "id": "p-2",
                                "image": "https://cdn.example.com/carousels/summer%20sale.png"
                              }
                            ]
                          },
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "category": "io.customer.push.carousel.v1",
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/summer%20sale.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "link_number": #"""
        {
          "name": "link_number",
          "description": "A card link that's a number rather than a string. Services refuses a field of the wrong type. The SDKs ignore the link, so a tap on that card opens the push's own link.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png",
                "link": 7
              }
            ]
          },
          "services_error_paths": [
            "cards[1].link"
          ],
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2"
          ],
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"link\":7}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "link": 7
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "link": 7
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "link_with_space": #"""
        {
          "name": "link_with_space",
          "description": "A web link with a space, which iOS 15 and 16 can't read as written, so a tap would open the fallback link. Services sends it percent-encoded, as it does an image. An app link is sent as written.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png",
                "link": "https://example.com/summer sale"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png",
                "link": "app://picks/summer sale"
              }
            ]
          },
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2"
          ],
          "routes": {
            "android_fcm": {
              "expect": "carousel",
              "size": 592,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"link\":\"https://example.com/summer%20sale\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"link\":\"app://picks/summer sale\"}]}",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"link\":\"https://example.com/summer%20sale\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"link\":\"app://picks/summer sale\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "carousel",
              "size": 645,
              "request": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "link": "https://example.com/summer%20sale"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "link": "app://picks/summer sale"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "link": "https://example.com/summer%20sale"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "link": "app://picks/summer sale"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "carousel",
              "size": 875,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "carousel": {
                            "v": 1,
                            "cards": [
                              {
                                "id": "p-1",
                                "image": "https://cdn.example.com/carousels/card-1.png",
                                "link": "https://example.com/summer%20sale"
                              },
                              {
                                "id": "p-2",
                                "image": "https://cdn.example.com/carousels/card-2.png",
                                "link": "app://picks/summer sale"
                              }
                            ]
                          },
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "category": "io.customer.push.carousel.v1",
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "link": "https://example.com/summer%20sale"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "link": "app://picks/summer sale"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "missing_image": #"""
        {
          "name": "missing_image",
          "description": "Every card needs an image. The SDKs skip a card without one, which leaves one card here, so they show the fallback.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "title": "No image"
              }
            ]
          },
          "services_error_paths": [
            "cards[1].image"
          ],
          "sdk_expect": "fallback",
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"title\":\"No image\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "title": "No image"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "title": "No image"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "missing_image_of_three": #"""
        {
          "name": "missing_image_of_three",
          "description": "One card of three has no image. Services refuses the carousel. The SDKs skip that card and show the other two.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "title": "No image"
              },
              {
                "id": "p-3",
                "image": "https://cdn.example.com/carousels/card-3.png"
              }
            ]
          },
          "services_error_paths": [
            "cards[1].image"
          ],
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-3"
          ],
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"title\":\"No image\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "title": "No image"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "title": "No image"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "one_card": #"""
        {
          "name": "one_card",
          "description": "Fewer than two cards.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              }
            ]
          },
          "services_error_paths": [
            "cards"
          ],
          "sdk_expect": "fallback",
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "six_cards": #"""
        {
          "name": "six_cards",
          "description": "More cards than services sends, but within the 10 the SDKs accept.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png"
              },
              {
                "id": "p-3",
                "image": "https://cdn.example.com/carousels/card-3.png"
              },
              {
                "id": "p-4",
                "image": "https://cdn.example.com/carousels/card-4.png"
              },
              {
                "id": "p-5",
                "image": "https://cdn.example.com/carousels/card-5.png"
              },
              {
                "id": "p-6",
                "image": "https://cdn.example.com/carousels/card-6.png"
              }
            ]
          },
          "services_error_paths": [
            "cards"
          ],
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2",
            "p-3",
            "p-4",
            "p-5",
            "p-6"
          ],
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\"},{\"id\":\"p-4\",\"image\":\"https://cdn.example.com/carousels/card-4.png\"},{\"id\":\"p-5\",\"image\":\"https://cdn.example.com/carousels/card-5.png\"},{\"id\":\"p-6\",\"image\":\"https://cdn.example.com/carousels/card-6.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png"
                        },
                        {
                          "id": "p-6",
                          "image": "https://cdn.example.com/carousels/card-6.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png"
                        },
                        {
                          "id": "p-6",
                          "image": "https://cdn.example.com/carousels/card-6.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "size_at_limit_android_fcm": #"""
        {
          "name": "size_at_limit_android_fcm",
          "description": "The android_fcm request measures exactly 4096 bytes, so that route sends the carousel.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png",
                "title": "Summer sneakers",
                "subtitle": "New this week",
                "link": "app://picks/sneakers"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png",
                "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                "subtitle": "Up to 30% off — today only",
                "link": "app://picks/jackets?ref=push\u0026utm=carousel"
              },
              {
                "id": "p-3",
                "image": "https://cdn.example.com/carousels/card-3.png",
                "title": "Weekend bags",
                "link": "https://shop.example.com/bags"
              },
              {
                "id": "p-4",
                "image": "https://cdn.example.com/carousels/card-4.png",
                "subtitle": "No title on this card"
              },
              {
                "id": "p-5",
                "image": "https://cdn.example.com/carousels/card-5.png",
                "title": "Café crème",
                "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "link": "app://picks/café"
              }
            ]
          },
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2",
            "p-3",
            "p-4",
            "p-5"
          ],
          "routes": {
            "android_fcm": {
              "expect": "carousel",
              "size": 4096,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"title\":\"Summer sneakers\",\"subtitle\":\"New this week\",\"link\":\"app://picks/sneakers\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"title\":\"Rain jackets ☔ \\u0026 \\u003cmore\\u003e\",\"subtitle\":\"Up to 30% off — today only\",\"link\":\"app://picks/jackets?ref=push\\u0026utm=carousel\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\",\"title\":\"Weekend bags\",\"link\":\"https://shop.example.com/bags\"},{\"id\":\"p-4\",\"image\":\"https://cdn.example.com/carousels/card-4.png\",\"subtitle\":\"No title on this card\"},{\"id\":\"p-5\",\"image\":\"https://cdn.example.com/carousels/card-5.png\",\"title\":\"Café crème\",\"subtitle\":\"Ünïcode and \\\"quotes\\\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx\",\"link\":\"app://picks/café\"}]}",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"title\":\"Summer sneakers\",\"subtitle\":\"New this week\",\"link\":\"app://picks/sneakers\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"title\":\"Rain jackets ☔ \\u0026 \\u003cmore\\u003e\",\"subtitle\":\"Up to 30% off — today only\",\"link\":\"app://picks/jackets?ref=push\\u0026utm=carousel\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\",\"title\":\"Weekend bags\",\"link\":\"https://shop.example.com/bags\"},{\"id\":\"p-4\",\"image\":\"https://cdn.example.com/carousels/card-4.png\",\"subtitle\":\"No title on this card\"},{\"id\":\"p-5\",\"image\":\"https://cdn.example.com/carousels/card-5.png\",\"title\":\"Café crème\",\"subtitle\":\"Ünïcode and \\\"quotes\\\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx\",\"link\":\"app://picks/café\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "too_large",
              "size": 362,
              "carousel_size": 4149,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "too_large",
              "size": 592,
              "carousel_size": 4379,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "size_at_limit_ios_apns": #"""
        {
          "name": "size_at_limit_ios_apns",
          "description": "The ios_apns request measures exactly 4096 bytes, so that route sends the carousel.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png",
                "title": "Summer sneakers",
                "subtitle": "New this week",
                "link": "app://picks/sneakers"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png",
                "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                "subtitle": "Up to 30% off — today only",
                "link": "app://picks/jackets?ref=push\u0026utm=carousel"
              },
              {
                "id": "p-3",
                "image": "https://cdn.example.com/carousels/card-3.png",
                "title": "Weekend bags",
                "link": "https://shop.example.com/bags"
              },
              {
                "id": "p-4",
                "image": "https://cdn.example.com/carousels/card-4.png",
                "subtitle": "No title on this card"
              },
              {
                "id": "p-5",
                "image": "https://cdn.example.com/carousels/card-5.png",
                "title": "Café crème",
                "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "link": "app://picks/café"
              }
            ]
          },
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2",
            "p-3",
            "p-4",
            "p-5"
          ],
          "routes": {
            "android_fcm": {
              "expect": "carousel",
              "size": 4043,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"title\":\"Summer sneakers\",\"subtitle\":\"New this week\",\"link\":\"app://picks/sneakers\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"title\":\"Rain jackets ☔ \\u0026 \\u003cmore\\u003e\",\"subtitle\":\"Up to 30% off — today only\",\"link\":\"app://picks/jackets?ref=push\\u0026utm=carousel\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\",\"title\":\"Weekend bags\",\"link\":\"https://shop.example.com/bags\"},{\"id\":\"p-4\",\"image\":\"https://cdn.example.com/carousels/card-4.png\",\"subtitle\":\"No title on this card\"},{\"id\":\"p-5\",\"image\":\"https://cdn.example.com/carousels/card-5.png\",\"title\":\"Café crème\",\"subtitle\":\"Ünïcode and \\\"quotes\\\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx\",\"link\":\"app://picks/café\"}]}",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"title\":\"Summer sneakers\",\"subtitle\":\"New this week\",\"link\":\"app://picks/sneakers\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"title\":\"Rain jackets ☔ \\u0026 \\u003cmore\\u003e\",\"subtitle\":\"Up to 30% off — today only\",\"link\":\"app://picks/jackets?ref=push\\u0026utm=carousel\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\",\"title\":\"Weekend bags\",\"link\":\"https://shop.example.com/bags\"},{\"id\":\"p-4\",\"image\":\"https://cdn.example.com/carousels/card-4.png\",\"subtitle\":\"No title on this card\"},{\"id\":\"p-5\",\"image\":\"https://cdn.example.com/carousels/card-5.png\",\"title\":\"Café crème\",\"subtitle\":\"Ünïcode and \\\"quotes\\\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx\",\"link\":\"app://picks/café\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "carousel",
              "size": 4096,
              "request": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "too_large",
              "size": 592,
              "carousel_size": 4326,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "size_at_limit_ios_fcm": #"""
        {
          "name": "size_at_limit_ios_fcm",
          "description": "The ios_fcm request measures exactly 3926 bytes, so that route sends the carousel.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png",
                "title": "Summer sneakers",
                "subtitle": "New this week",
                "link": "app://picks/sneakers"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png",
                "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                "subtitle": "Up to 30% off — today only",
                "link": "app://picks/jackets?ref=push\u0026utm=carousel"
              },
              {
                "id": "p-3",
                "image": "https://cdn.example.com/carousels/card-3.png",
                "title": "Weekend bags",
                "link": "https://shop.example.com/bags"
              },
              {
                "id": "p-4",
                "image": "https://cdn.example.com/carousels/card-4.png",
                "subtitle": "No title on this card"
              },
              {
                "id": "p-5",
                "image": "https://cdn.example.com/carousels/card-5.png",
                "title": "Café crème",
                "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "link": "app://picks/café"
              }
            ]
          },
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2",
            "p-3",
            "p-4",
            "p-5"
          ],
          "routes": {
            "android_fcm": {
              "expect": "carousel",
              "size": 3643,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"title\":\"Summer sneakers\",\"subtitle\":\"New this week\",\"link\":\"app://picks/sneakers\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"title\":\"Rain jackets ☔ \\u0026 \\u003cmore\\u003e\",\"subtitle\":\"Up to 30% off — today only\",\"link\":\"app://picks/jackets?ref=push\\u0026utm=carousel\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\",\"title\":\"Weekend bags\",\"link\":\"https://shop.example.com/bags\"},{\"id\":\"p-4\",\"image\":\"https://cdn.example.com/carousels/card-4.png\",\"subtitle\":\"No title on this card\"},{\"id\":\"p-5\",\"image\":\"https://cdn.example.com/carousels/card-5.png\",\"title\":\"Café crème\",\"subtitle\":\"Ünïcode and \\\"quotes\\\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx\",\"link\":\"app://picks/café\"}]}",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"title\":\"Summer sneakers\",\"subtitle\":\"New this week\",\"link\":\"app://picks/sneakers\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"title\":\"Rain jackets ☔ \\u0026 \\u003cmore\\u003e\",\"subtitle\":\"Up to 30% off — today only\",\"link\":\"app://picks/jackets?ref=push\\u0026utm=carousel\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\",\"title\":\"Weekend bags\",\"link\":\"https://shop.example.com/bags\"},{\"id\":\"p-4\",\"image\":\"https://cdn.example.com/carousels/card-4.png\",\"subtitle\":\"No title on this card\"},{\"id\":\"p-5\",\"image\":\"https://cdn.example.com/carousels/card-5.png\",\"title\":\"Café crème\",\"subtitle\":\"Ünïcode and \\\"quotes\\\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx\",\"link\":\"app://picks/café\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "carousel",
              "size": 3696,
              "request": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "carousel",
              "size": 3926,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "carousel": {
                            "v": 1,
                            "cards": [
                              {
                                "id": "p-1",
                                "image": "https://cdn.example.com/carousels/card-1.png",
                                "title": "Summer sneakers",
                                "subtitle": "New this week",
                                "link": "app://picks/sneakers"
                              },
                              {
                                "id": "p-2",
                                "image": "https://cdn.example.com/carousels/card-2.png",
                                "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                                "subtitle": "Up to 30% off — today only",
                                "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                              },
                              {
                                "id": "p-3",
                                "image": "https://cdn.example.com/carousels/card-3.png",
                                "title": "Weekend bags",
                                "link": "https://shop.example.com/bags"
                              },
                              {
                                "id": "p-4",
                                "image": "https://cdn.example.com/carousels/card-4.png",
                                "subtitle": "No title on this card"
                              },
                              {
                                "id": "p-5",
                                "image": "https://cdn.example.com/carousels/card-5.png",
                                "title": "Café crème",
                                "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                                "link": "app://picks/café"
                              }
                            ]
                          },
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "category": "io.customer.push.carousel.v1",
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "size_over_limit_android_fcm": #"""
        {
          "name": "size_over_limit_android_fcm",
          "description": "The android_fcm request with the carousel would measure 4097 bytes, so that route sends the fallback alone.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png",
                "title": "Summer sneakers",
                "subtitle": "New this week",
                "link": "app://picks/sneakers"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png",
                "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                "subtitle": "Up to 30% off — today only",
                "link": "app://picks/jackets?ref=push\u0026utm=carousel"
              },
              {
                "id": "p-3",
                "image": "https://cdn.example.com/carousels/card-3.png",
                "title": "Weekend bags",
                "link": "https://shop.example.com/bags"
              },
              {
                "id": "p-4",
                "image": "https://cdn.example.com/carousels/card-4.png",
                "subtitle": "No title on this card"
              },
              {
                "id": "p-5",
                "image": "https://cdn.example.com/carousels/card-5.png",
                "title": "Café crème",
                "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "link": "app://picks/café"
              }
            ]
          },
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2",
            "p-3",
            "p-4",
            "p-5"
          ],
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "too_large",
              "size": 351,
              "carousel_size": 4097,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"title\":\"Summer sneakers\",\"subtitle\":\"New this week\",\"link\":\"app://picks/sneakers\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"title\":\"Rain jackets ☔ \\u0026 \\u003cmore\\u003e\",\"subtitle\":\"Up to 30% off — today only\",\"link\":\"app://picks/jackets?ref=push\\u0026utm=carousel\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\",\"title\":\"Weekend bags\",\"link\":\"https://shop.example.com/bags\"},{\"id\":\"p-4\",\"image\":\"https://cdn.example.com/carousels/card-4.png\",\"subtitle\":\"No title on this card\"},{\"id\":\"p-5\",\"image\":\"https://cdn.example.com/carousels/card-5.png\",\"title\":\"Café crème\",\"subtitle\":\"Ünïcode and \\\"quotes\\\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx\",\"link\":\"app://picks/café\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "too_large",
              "size": 362,
              "carousel_size": 4150,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "too_large",
              "size": 592,
              "carousel_size": 4380,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "size_over_limit_ios_apns": #"""
        {
          "name": "size_over_limit_ios_apns",
          "description": "The ios_apns request with the carousel would measure 4097 bytes, so that route sends the fallback alone.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png",
                "title": "Summer sneakers",
                "subtitle": "New this week",
                "link": "app://picks/sneakers"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png",
                "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                "subtitle": "Up to 30% off — today only",
                "link": "app://picks/jackets?ref=push\u0026utm=carousel"
              },
              {
                "id": "p-3",
                "image": "https://cdn.example.com/carousels/card-3.png",
                "title": "Weekend bags",
                "link": "https://shop.example.com/bags"
              },
              {
                "id": "p-4",
                "image": "https://cdn.example.com/carousels/card-4.png",
                "subtitle": "No title on this card"
              },
              {
                "id": "p-5",
                "image": "https://cdn.example.com/carousels/card-5.png",
                "title": "Café crème",
                "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "link": "app://picks/café"
              }
            ]
          },
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2",
            "p-3",
            "p-4",
            "p-5"
          ],
          "routes": {
            "android_fcm": {
              "expect": "carousel",
              "size": 4044,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"title\":\"Summer sneakers\",\"subtitle\":\"New this week\",\"link\":\"app://picks/sneakers\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"title\":\"Rain jackets ☔ \\u0026 \\u003cmore\\u003e\",\"subtitle\":\"Up to 30% off — today only\",\"link\":\"app://picks/jackets?ref=push\\u0026utm=carousel\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\",\"title\":\"Weekend bags\",\"link\":\"https://shop.example.com/bags\"},{\"id\":\"p-4\",\"image\":\"https://cdn.example.com/carousels/card-4.png\",\"subtitle\":\"No title on this card\"},{\"id\":\"p-5\",\"image\":\"https://cdn.example.com/carousels/card-5.png\",\"title\":\"Café crème\",\"subtitle\":\"Ünïcode and \\\"quotes\\\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx\",\"link\":\"app://picks/café\"}]}",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"title\":\"Summer sneakers\",\"subtitle\":\"New this week\",\"link\":\"app://picks/sneakers\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"title\":\"Rain jackets ☔ \\u0026 \\u003cmore\\u003e\",\"subtitle\":\"Up to 30% off — today only\",\"link\":\"app://picks/jackets?ref=push\\u0026utm=carousel\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\",\"title\":\"Weekend bags\",\"link\":\"https://shop.example.com/bags\"},{\"id\":\"p-4\",\"image\":\"https://cdn.example.com/carousels/card-4.png\",\"subtitle\":\"No title on this card\"},{\"id\":\"p-5\",\"image\":\"https://cdn.example.com/carousels/card-5.png\",\"title\":\"Café crème\",\"subtitle\":\"Ünïcode and \\\"quotes\\\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx\",\"link\":\"app://picks/café\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "too_large",
              "size": 362,
              "carousel_size": 4097,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "too_large",
              "size": 592,
              "carousel_size": 4327,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "size_over_limit_ios_fcm": #"""
        {
          "name": "size_over_limit_ios_fcm",
          "description": "The ios_fcm request with the carousel would measure 3927 bytes, so that route sends the fallback alone.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png",
                "title": "Summer sneakers",
                "subtitle": "New this week",
                "link": "app://picks/sneakers"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png",
                "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                "subtitle": "Up to 30% off — today only",
                "link": "app://picks/jackets?ref=push\u0026utm=carousel"
              },
              {
                "id": "p-3",
                "image": "https://cdn.example.com/carousels/card-3.png",
                "title": "Weekend bags",
                "link": "https://shop.example.com/bags"
              },
              {
                "id": "p-4",
                "image": "https://cdn.example.com/carousels/card-4.png",
                "subtitle": "No title on this card"
              },
              {
                "id": "p-5",
                "image": "https://cdn.example.com/carousels/card-5.png",
                "title": "Café crème",
                "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "link": "app://picks/café"
              }
            ]
          },
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2",
            "p-3",
            "p-4",
            "p-5"
          ],
          "routes": {
            "android_fcm": {
              "expect": "carousel",
              "size": 3644,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"title\":\"Summer sneakers\",\"subtitle\":\"New this week\",\"link\":\"app://picks/sneakers\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"title\":\"Rain jackets ☔ \\u0026 \\u003cmore\\u003e\",\"subtitle\":\"Up to 30% off — today only\",\"link\":\"app://picks/jackets?ref=push\\u0026utm=carousel\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\",\"title\":\"Weekend bags\",\"link\":\"https://shop.example.com/bags\"},{\"id\":\"p-4\",\"image\":\"https://cdn.example.com/carousels/card-4.png\",\"subtitle\":\"No title on this card\"},{\"id\":\"p-5\",\"image\":\"https://cdn.example.com/carousels/card-5.png\",\"title\":\"Café crème\",\"subtitle\":\"Ünïcode and \\\"quotes\\\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx\",\"link\":\"app://picks/café\"}]}",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"title\":\"Summer sneakers\",\"subtitle\":\"New this week\",\"link\":\"app://picks/sneakers\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"title\":\"Rain jackets ☔ \\u0026 \\u003cmore\\u003e\",\"subtitle\":\"Up to 30% off — today only\",\"link\":\"app://picks/jackets?ref=push\\u0026utm=carousel\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\",\"title\":\"Weekend bags\",\"link\":\"https://shop.example.com/bags\"},{\"id\":\"p-4\",\"image\":\"https://cdn.example.com/carousels/card-4.png\",\"subtitle\":\"No title on this card\"},{\"id\":\"p-5\",\"image\":\"https://cdn.example.com/carousels/card-5.png\",\"title\":\"Café crème\",\"subtitle\":\"Ünïcode and \\\"quotes\\\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx\",\"link\":\"app://picks/café\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "carousel",
              "size": 3697,
              "request": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "too_large",
              "size": 592,
              "carousel_size": 3927,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "title_empty": #"""
        {
          "name": "title_empty",
          "description": "A card title that's an empty string. Services sends the carousel without it, and the SDKs, given it as written, treat it as missing.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png",
                "title": ""
              }
            ]
          },
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2"
          ],
          "routes": {
            "android_fcm": {
              "expect": "carousel",
              "size": 516,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"title\":\"\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "carousel",
              "size": 569,
              "request": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": ""
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "carousel",
              "size": 799,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "carousel": {
                            "v": 1,
                            "cards": [
                              {
                                "id": "p-1",
                                "image": "https://cdn.example.com/carousels/card-1.png"
                              },
                              {
                                "id": "p-2",
                                "image": "https://cdn.example.com/carousels/card-2.png"
                              }
                            ]
                          },
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "category": "io.customer.push.carousel.v1",
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": ""
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "title_number": #"""
        {
          "name": "title_number",
          "description": "A card title that's a number rather than a string. Services refuses a field of the wrong type. The SDKs ignore the title and show both cards.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png",
                "title": 7
              }
            ]
          },
          "services_error_paths": [
            "cards[1].title"
          ],
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2"
          ],
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"title\":7}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": 7
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": 7
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "unknown_fields_ignored": #"""
        {
          "name": "unknown_fields_ignored",
          "description": "Fields the contract doesn't know, on the carousel and on a card, are ignored. Names match case-sensitively, so V and ID are unknown too.",
          "carousel": {
            "v": 1,
            "V": 2,
            "theme": "dark",
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png",
                "ID": "P-9",
                "badge": "new"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png"
              }
            ]
          },
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2"
          ],
          "routes": {
            "android_fcm": {
              "expect": "carousel",
              "size": 516,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"V\":2,\"theme\":\"dark\",\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"ID\":\"P-9\",\"badge\":\"new\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "carousel",
              "size": 569,
              "request": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "V": 2,
                      "theme": "dark",
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "ID": "P-9",
                          "badge": "new"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "carousel",
              "size": 799,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "carousel": {
                            "v": 1,
                            "cards": [
                              {
                                "id": "p-1",
                                "image": "https://cdn.example.com/carousels/card-1.png"
                              },
                              {
                                "id": "p-2",
                                "image": "https://cdn.example.com/carousels/card-2.png"
                              }
                            ]
                          },
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "category": "io.customer.push.carousel.v1",
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "V": 2,
                      "theme": "dark",
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "ID": "P-9",
                          "badge": "new"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "valid_five_cards": #"""
        {
          "name": "valid_five_cards",
          "description": "The most cards services sends, with every optional field, Unicode, quotes and characters JSON encoders escape.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png",
                "title": "Summer sneakers",
                "subtitle": "New this week",
                "link": "app://picks/sneakers"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png",
                "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                "subtitle": "Up to 30% off — today only",
                "link": "app://picks/jackets?ref=push\u0026utm=carousel"
              },
              {
                "id": "p-3",
                "image": "https://cdn.example.com/carousels/card-3.png",
                "title": "Weekend bags",
                "link": "https://shop.example.com/bags"
              },
              {
                "id": "p-4",
                "image": "https://cdn.example.com/carousels/card-4.png",
                "subtitle": "No title on this card"
              },
              {
                "id": "p-5",
                "image": "https://cdn.example.com/carousels/card-5.png",
                "title": "Café crème",
                "subtitle": "Ünïcode and \"quotes\"",
                "link": "app://picks/café"
              }
            ]
          },
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2",
            "p-3",
            "p-4",
            "p-5"
          ],
          "routes": {
            "android_fcm": {
              "expect": "carousel",
              "size": 1137,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"title\":\"Summer sneakers\",\"subtitle\":\"New this week\",\"link\":\"app://picks/sneakers\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"title\":\"Rain jackets ☔ \\u0026 \\u003cmore\\u003e\",\"subtitle\":\"Up to 30% off — today only\",\"link\":\"app://picks/jackets?ref=push\\u0026utm=carousel\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\",\"title\":\"Weekend bags\",\"link\":\"https://shop.example.com/bags\"},{\"id\":\"p-4\",\"image\":\"https://cdn.example.com/carousels/card-4.png\",\"subtitle\":\"No title on this card\"},{\"id\":\"p-5\",\"image\":\"https://cdn.example.com/carousels/card-5.png\",\"title\":\"Café crème\",\"subtitle\":\"Ünïcode and \\\"quotes\\\"\",\"link\":\"app://picks/café\"}]}",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\",\"title\":\"Summer sneakers\",\"subtitle\":\"New this week\",\"link\":\"app://picks/sneakers\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\",\"title\":\"Rain jackets ☔ \\u0026 \\u003cmore\\u003e\",\"subtitle\":\"Up to 30% off — today only\",\"link\":\"app://picks/jackets?ref=push\\u0026utm=carousel\"},{\"id\":\"p-3\",\"image\":\"https://cdn.example.com/carousels/card-3.png\",\"title\":\"Weekend bags\",\"link\":\"https://shop.example.com/bags\"},{\"id\":\"p-4\",\"image\":\"https://cdn.example.com/carousels/card-4.png\",\"subtitle\":\"No title on this card\"},{\"id\":\"p-5\",\"image\":\"https://cdn.example.com/carousels/card-5.png\",\"title\":\"Café crème\",\"subtitle\":\"Ünïcode and \\\"quotes\\\"\",\"link\":\"app://picks/café\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "carousel",
              "size": 1190,
              "request": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "carousel",
              "size": 1420,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "carousel": {
                            "v": 1,
                            "cards": [
                              {
                                "id": "p-1",
                                "image": "https://cdn.example.com/carousels/card-1.png",
                                "title": "Summer sneakers",
                                "subtitle": "New this week",
                                "link": "app://picks/sneakers"
                              },
                              {
                                "id": "p-2",
                                "image": "https://cdn.example.com/carousels/card-2.png",
                                "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                                "subtitle": "Up to 30% off — today only",
                                "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                              },
                              {
                                "id": "p-3",
                                "image": "https://cdn.example.com/carousels/card-3.png",
                                "title": "Weekend bags",
                                "link": "https://shop.example.com/bags"
                              },
                              {
                                "id": "p-4",
                                "image": "https://cdn.example.com/carousels/card-4.png",
                                "subtitle": "No title on this card"
                              },
                              {
                                "id": "p-5",
                                "image": "https://cdn.example.com/carousels/card-5.png",
                                "title": "Café crème",
                                "subtitle": "Ünïcode and \"quotes\"",
                                "link": "app://picks/café"
                              }
                            ]
                          },
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "category": "io.customer.push.carousel.v1",
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png",
                          "title": "Summer sneakers",
                          "subtitle": "New this week",
                          "link": "app://picks/sneakers"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png",
                          "title": "Rain jackets ☔ \u0026 \u003cmore\u003e",
                          "subtitle": "Up to 30% off — today only",
                          "link": "app://picks/jackets?ref=push\u0026utm=carousel"
                        },
                        {
                          "id": "p-3",
                          "image": "https://cdn.example.com/carousels/card-3.png",
                          "title": "Weekend bags",
                          "link": "https://shop.example.com/bags"
                        },
                        {
                          "id": "p-4",
                          "image": "https://cdn.example.com/carousels/card-4.png",
                          "subtitle": "No title on this card"
                        },
                        {
                          "id": "p-5",
                          "image": "https://cdn.example.com/carousels/card-5.png",
                          "title": "Café crème",
                          "subtitle": "Ünïcode and \"quotes\"",
                          "link": "app://picks/café"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "valid_two_cards_minimal": #"""
        {
          "name": "valid_two_cards_minimal",
          "description": "The smallest valid carousel: two cards with only an id and an image.",
          "carousel": {
            "v": 1,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png"
              }
            ]
          },
          "sdk_expect": "carousel",
          "sdk_cards": [
            "p-1",
            "p-2"
          ],
          "routes": {
            "android_fcm": {
              "expect": "carousel",
              "size": 516,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "carousel",
              "size": 569,
              "request": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "carousel",
              "size": 799,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "carousel": {
                            "v": 1,
                            "cards": [
                              {
                                "id": "p-1",
                                "image": "https://cdn.example.com/carousels/card-1.png"
                              },
                              {
                                "id": "p-2",
                                "image": "https://cdn.example.com/carousels/card-2.png"
                              }
                            ]
                          },
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "category": "io.customer.push.carousel.v1",
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "version_2": #"""
        {
          "name": "version_2",
          "description": "A version newer than v1.",
          "carousel": {
            "v": 2,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png"
              }
            ]
          },
          "services_error_paths": [
            "v"
          ],
          "sdk_expect": "fallback",
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":2,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 2,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 2,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "version_boolean": #"""
        {
          "name": "version_boolean",
          "description": "A version that's true rather than the number 1.",
          "carousel": {
            "v": true,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png"
              }
            ]
          },
          "services_error_paths": [
            "v"
          ],
          "sdk_expect": "fallback",
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":true,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": true,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": true,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "version_decimal_one": #"""
        {
          "name": "version_decimal_one",
          "description": "A version written 1.0, which isn't the integer 1.",
          "carousel": {
            "v": 1.0,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png"
              }
            ]
          },
          "services_error_paths": [
            "v"
          ],
          "sdk_expect": "fallback",
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1.0,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1.0,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1.0,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "version_fractional": #"""
        {
          "name": "version_fractional",
          "description": "A version that isn't a whole number.",
          "carousel": {
            "v": 1.5,
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png"
              }
            ]
          },
          "services_error_paths": [
            "v"
          ],
          "sdk_expect": "fallback",
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":1.5,\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1.5,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": 1.5,
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "version_missing": #"""
        {
          "name": "version_missing",
          "description": "No version.",
          "carousel": {
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png"
              }
            ]
          },
          "services_error_paths": [
            "v"
          ],
          "sdk_expect": "fallback",
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#,
        "version_string": #"""
        {
          "name": "version_string",
          "description": "A version that's the string \"1\" rather than the number 1.",
          "carousel": {
            "v": "1",
            "cards": [
              {
                "id": "p-1",
                "image": "https://cdn.example.com/carousels/card-1.png"
              },
              {
                "id": "p-2",
                "image": "https://cdn.example.com/carousels/card-2.png"
              }
            ]
          },
          "services_error_paths": [
            "v"
          ],
          "sdk_expect": "fallback",
          "routes": {
            "android_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 351,
              "request": {
                "message": {
                  "android": {
                    "priority": "normal"
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                    "body": "Three picks for you",
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks",
                    "title": "This week's picks"
                  }
                }
              },
              "device": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              },
              "sdk_input": {
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "body": "Three picks for you",
                "cio_carousel": "{\"v\":\"1\",\"cards\":[{\"id\":\"p-1\",\"image\":\"https://cdn.example.com/carousels/card-1.png\"},{\"id\":\"p-2\",\"image\":\"https://cdn.example.com/carousels/card-2.png\"}]}",
                "image": "https://cdn.example.com/carousels/fallback.png",
                "link": "app://picks",
                "title": "This week's picks"
              }
            },
            "ios_apns": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 362,
              "request": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                }
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": "1",
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                }
              }
            },
            "ios_fcm": {
              "expect": "fallback",
              "fallback_reason": "invalid",
              "size": 592,
              "request": {
                "message": {
                  "apns": {
                    "headers": {
                      "apns-priority": "10"
                    },
                    "payload": {
                      "CIO": {
                        "push": {
                          "image": "https://cdn.example.com/carousels/fallback.png",
                          "link": "app://picks"
                        }
                      },
                      "aps": {
                        "alert": {
                          "body": "Three picks for you",
                          "title": "This week's picks"
                        },
                        "mutable-content": 1,
                        "sound": "default"
                      }
                    }
                  },
                  "data": {
                    "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                    "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
                  }
                }
              },
              "device": {
                "CIO": {
                  "push": {
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              },
              "sdk_input": {
                "CIO": {
                  "push": {
                    "carousel": {
                      "v": "1",
                      "cards": [
                        {
                          "id": "p-1",
                          "image": "https://cdn.example.com/carousels/card-1.png"
                        },
                        {
                          "id": "p-2",
                          "image": "https://cdn.example.com/carousels/card-2.png"
                        }
                      ]
                    },
                    "image": "https://cdn.example.com/carousels/fallback.png",
                    "link": "app://picks"
                  }
                },
                "CIO-Delivery-ID": "dgTAxAcBBbHR-dYD4sgFZml4dHVyZS11dWlkLTAwMQ==",
                "CIO-Delivery-Token": "fixture-fcm-token-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
                "aps": {
                  "alert": {
                    "body": "Three picks for you",
                    "title": "This week's picks"
                  },
                  "category": "io.customer.push.carousel.v1",
                  "mutable-content": 1,
                  "sound": "default"
                },
                "gcm.message_id": "1765432109876543",
                "google.c.a.e": "1",
                "google.c.fid": "cIoFixtureFid000000001",
                "google.c.sender.id": "123456789012"
              }
            }
          }
        }

        """#
    ]
}
