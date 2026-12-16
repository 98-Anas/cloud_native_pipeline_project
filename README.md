# Cloud-Native Spring Boot Pipeline

## Overview

This project implements a fully automated cloud-native pipeline for a Java Spring Boot application, leveraging:

* **Terraform** for AWS infrastructure (VPC, EC2 instances, ECR repository)
* **Ansible** for configuring a k3s Kubernetes cluster on EC2
* **Docker** for containerizing the Spring Boot application
* **AWS ECR** for Docker image registry
* **GitLab CI/CD** for end-to-end automation (build, test, push, deploy)
* **Kubernetes** (k3s) for application deployment and exposure via NodePort

All stages—from infrastructure provisioning to deployment and smoke tests—are executed automatically via a GitLab CI/CD pipeline.

---

## Workflow Diagram
![workflow](workflow.png)

---

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Repository Structure](#repository-structure)
3. [Phase 1: Infrastructure (Terraform)](#phase-1-infrastructure-terraform)
4. [Phase 2: Configuration (Ansible)](#phase-2-configuration-ansible)
5. [Phase 3: CI/CD Pipeline & Deployment](#phase-3-cicd-pipeline--deployment)
6. [GitLab CI/CD Variables](#gitlab-cicd-variables)
7. [Usage](#usage)
8. [Cleanup](#cleanup)
9. [License](#license)

---

## Prerequisites

* **Local Machine** or VM with:

  * Terraform v1.5+
  * Ansible 2.9+
  * Docker
  * AWS CLI configured with valid credentials
  * Git
* **AWS Account** with permissions for EC2, VPC, ECR, IAM
* **GitLab** account and a project to host this repository

---

## Repository Structure

```text
cloud_native_spring_boot/
├── LICENSE
├── README.md
├── ansible
│   ├── ansible.cfg
│   ├── inventory.yml
│   ├── playbook.yml
│   ├── roles
│   │   ├── common
│   │   │   └── tasks
│   │   │       └── main.yml
│   │   ├── k3s_agent
│   │   │   └── tasks
│   │   │       └── main.yml
│   │   └── k3s_control_plane
│   │       └── tasks
│   │           └── main.yml
│   └── run.sh
├── app
│   ├── Dockerfile
│   ├── Jenkinsfile
│   ├── README.md
│   ├── images
│   │   ├── artifact.png
│   │   ├── ecr.png
│   │   ├── featureone.png
│   │   ├── infra-diagram.jpg
│   │   ├── pipeline-diagram.jpg
│   │   ├── stage-view.png
│   │   └── webhook.png
│   ├── mvnw
│   ├── mvnw.cmd
│   ├── pom.xml
│   ├── src
│   │   ├── main
│   │   │   ├── java
│   │   │   │   └── com
│   │   │   │       └── example
│   │   │   │           └── demo
│   │   │   │               ├── DemoApplication.java
│   │   │   │               └── FeatureOneController.java
│   │   │   └── resources
│   │   │       └── application.properties
│   │   └── test
│   │       └── java
│   │           └── com
│   │               └── example
│   │                   └── demo
│   │                       └── DemoApplicationTests.java
│   └── vars
│       ├── buildDockerImage.groovy
│       ├── pushAndScanECRImage.groovy
│       ├── sonarAnalysis.groovy
│       └── storeArtifact.groovy
├── k8s
│   ├── deployment.yml
│   └── service.yml
├── terraform
│   ├── inventory.yml
│   ├── main.tf
│   ├── modules
│   │   ├── ec2
│   │   │   ├── main.tf
│   │   │   └── variables.tf
│   │   ├── ecr
│   │   │   └── main.tf
│   │   └── vpc
│   │       └── main.tf
│   ├── outputs.tf
│   └── tf.json
└── workflow.png

30 directories, 41 files
```

---

## Phase 1: Infrastructure (Terraform)

1. **Initialize Terraform**

   ```bash
   cd terraform
   terraform init
   ```
2. **Apply configuration**

   ```bash
   terraform apply -auto-approve
   ```
3. **Outputs**

   * `control_plane_ip`: Public IP of k3s control node
   * `worker_ip`: Public IP of k3s worker node
   * `ecr_repo_url`: AWS ECR repository URI

---

## Phase 2: Configuration (Ansible)

1. **Prepare inventory** (`ansible/inventory.yml`):

   ```yaml
   all:
     children:
       controlplane:
         hosts:
           control-node:
             ansible_host: <control_plane_ip>
       worker:
         hosts:
           worker-node:
             ansible_host: <worker_ip>
   ```

2. **Run playbook**

   ```bash
   cd ansible
   ansible-playbook playbook.yml
   ```

3. **Verify cluster**

   ```bash
   ssh ubuntu@<control_plane_ip> kubectl get nodes
   ```

---

## Phase 3: CI/CD Pipeline & Deployment

1. **Spring Boot Build & Docker**

   ```bash
   cd app
   ./mvnw clean package -DskipTests
   docker build -t springboot-app .
   ```

2. **Configure GitLab CI/CD**

   * Add variables under **Settings > CI/CD > Variables** (see [GitLab CI/CD Variables](#gitlab-cicd-variables))

3. **Push code**

   ```bash
   git add .
   git commit -m "Initial pipeline setup"
   git push origin main
   ```

4. **Pipeline stages**

   * `test`: Run unit tests (every branch)
   * `build-and-push`: Build the image (the Dockerfile packages the JAR itself) and push it to ECR, tagged with the commit SHA and `latest`
   * `deploy`: Refresh the ECR pull secret, apply the manifests to k3s with that commit's image, and wait for the rollout
   * `smoke-test`: Verify `/actuator/health`

   Only `test` runs on other branches; the other stages run on the default branch.

5. **Verify deployment**

   ```bash
   ssh ubuntu@<control_plane_ip>
   kubectl get pods,svc
   curl http://<control_plane_ip>:30080/actuator/health
   ```

---

## GitLab CI/CD Variables

| Variable Name           | Description                                              |
| ----------------------- | -------------------------------------------------------- |
| `AWS_ACCESS_KEY_ID`     | AWS IAM access key                                       |
| `AWS_SECRET_ACCESS_KEY` | AWS IAM secret key                                       |
| `ECR_URL`               | `<account>.dkr.ecr.<region>.amazonaws.com/repo-name`     |
| `KUBECONFIG_CONTENT`    | Content of `/etc/rancher/k3s/k3s.yaml` from control node |
| `PUBLIC_NODE_IP`        | Public IP of the k3s control-plane instance              |
| `AWS_DEFAULT_REGION`    | Optional. Defaults to the region in `ECR_URL`            |

---

## Check Nodes Connectivity

Run the helper script to ensure SSH connectivity & deploy k3s:

```bash
chmod +x run.sh
./run.sh
```

Also, it runs `ansible-playbook`.

---

## Cleanup

To tear down AWS resources:

```bash
cd terraform
terraform destroy -auto-approve
```

---

## License

This project is provided under the MIT License.See [LICENSE](LICENSE) for details.
