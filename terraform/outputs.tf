output "control_plane_ip" {
  value = module.ec2.control_plane_ip
}

output "worker_ip" {
  value = module.ec2.worker_ip
}

output "ecr_repo_url" {
  value = module.ecr.ecr_repo_url
}
