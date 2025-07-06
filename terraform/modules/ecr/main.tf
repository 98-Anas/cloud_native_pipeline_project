variable "repository_name" {
  type        = string
  description = "Name of the ECR repository"
}

resource "aws_ecr_repository" "app" {
  name = var.repository_name

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Name = var.repository_name
  }
}

output "ecr_repo_url" {
  value = aws_ecr_repository.app.repository_url
}
