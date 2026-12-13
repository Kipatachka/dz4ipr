resource "yandex_alb_target_group" "main" {
  name = "dz4-tf-targets"

  target {
    subnet_id  = yandex_vpc_subnet.backend_d.id
    ip_address = yandex_compute_instance.backend[0].network_interface[0].ip_address
  }

  target {
    subnet_id  = yandex_vpc_subnet.backend_e.id
    ip_address = yandex_compute_instance.backend[1].network_interface[0].ip_address
  }
}

resource "yandex_alb_backend_group" "main" {
  name = "dz4-tf-backends"

  http_backend {
    name             = "web"
    weight           = 1
    port             = 8080
    target_group_ids = [yandex_alb_target_group.main.id]

    load_balancing_config {
      mode            = "ROUND_ROBIN"
      panic_threshold = 0
      strict_locality = false
    }

    healthcheck {
      timeout             = "2s"
      interval            = "5s"
      healthy_threshold   = 2
      unhealthy_threshold = 2
      healthcheck_port    = 8080

      http_healthcheck {
        path = "/"
      }
    }
  }
}

resource "yandex_alb_http_router" "main" {
  name = "dz4-tf-router"
}

resource "yandex_alb_virtual_host" "main" {
  name           = "dz4-tf-host"
  http_router_id = yandex_alb_http_router.main.id

  route {
    name = "web-route"

    http_route {
      http_route_action {
        backend_group_id = yandex_alb_backend_group.main.id
        timeout          = "10s"
      }
    }
  }
}

resource "yandex_alb_load_balancer" "main" {
  name               = "dz4-tf-alb"
  network_id         = yandex_vpc_network.main.id
  security_group_ids = [yandex_vpc_security_group.alb.id]

  allocation_policy {
    location {
      zone_id   = "ru-central1-a"
      subnet_id = yandex_vpc_subnet.main.id
    }
  }

  auto_scale_policy {
    min_zone_size = 2
    max_size      = 2
  }

  listener {
    name = "http"

    endpoint {
      address {
        external_ipv4_address {}
      }
      ports = [80]
    }

    http {
      handler {
        http_router_id = yandex_alb_http_router.main.id
      }
    }
  }

  log_options {
    disable = true
  }

  depends_on = [yandex_alb_virtual_host.main]
  timeouts {
    create = "60m"
    update = "60m"
    delete = "60m"
  }
}