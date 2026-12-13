output "balancer_ip" {
  value = yandex_alb_load_balancer.main.listener[0].endpoint[0].address[0].external_ipv4_address[0].address
}

output "backend_ips" {
  value = yandex_compute_instance.backend[*].network_interface[0].ip_address
}

output "ssh_ip" {
  value = yandex_compute_instance.backend[0].network_interface[0].nat_ip_address
}

output "subnet_cidr" {
  value = yandex_vpc_subnet.main.v4_cidr_blocks
}

output "backend_subnet_cidrs" {
  value = concat(yandex_vpc_subnet.backend_d.v4_cidr_blocks, yandex_vpc_subnet.backend_e.v4_cidr_blocks)
}