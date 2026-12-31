# ☁️ Kubernetes GitOps & Observability Platform

[![Terraform](https://img.shields.io/badge/Terraform-IaC-7B42BC?logo=terraform)](https://www.terraform.io/)
[![AWS](https://img.shields.io/badge/Cloud-AWS-orange?logo=amazonaws)](https://aws.amazon.com/)
[![Kubernetes](https://img.shields.io/badge/Orchestration-Kubernetes-326CE5?logo=kubernetes)](https://kubernetes.io/)
[![Argo CD](https://img.shields.io/badge/GitOps-ArgoCD-EF7B4D?logo=argo)](https://argo-cd.readthedocs.io/)
[![Prometheus](https://img.shields.io/badge/Monitoring-Prometheus-E6522C?logo=prometheus)](https://prometheus.io/)
[![Grafana](https://img.shields.io/badge/Observability-Grafana-F46800?logo=grafana)](https://grafana.com/)

## 📌 Project Overview

A cloud-native Kubernetes platform built on Amazon EKS, provisioned using Terraform and managed through GitOps with Argo CD.

The project demonstrates infrastructure automation, secure workload identity, containerisation, continuous integration and delivery, application deployment, monitoring and centralised logging.

The platform hosts an Incident Management application consisting of a Python Flask backend and a frontend, backed by Amazon RDS PostgreSQL.

Prometheus, Grafana, Grafana Alloy and Loki provide infrastructure monitoring and centralised log collection.

The development environment is designed to be provisioned for demonstrations and destroyed afterwards to control AWS costs.

## 🏗️ Architecture

The following diagram illustrates the AWS infrastructure, Kubernetes workloads, GitOps deployment process, application communication and observability components.

![Platform Architecture](gitops/docs/images/eks-gitops-design-v9%20(1).svg)

### Application request flow

1. An administrator accesses the Incident Management frontend using `kubectl port-forward` to the frontend Kubernetes Service.
2. The frontend sends HTTP API requests to the backend through its internal Kubernetes Service.
3. Kubernetes Service routes requests to the available backend Pod.
4. The Python Flask backend processes the request.
5. The backend connects to Amazon RDS PostgreSQL to read or update incident data.
6. The backend returns the response through the frontend application.

The frontend and backend communicate using Kubernetes Services and internal cluster networking.

**Network exposure:** The application currently uses internal Kubernetes Services. It does not have a public-facing Load Balancer or Ingress. Access is provided through port-forwarding for demonstration purposes.

**Future enhancement:** Public access could be introduced using Route 53, an AWS Load Balancer and Kubernetes Ingress.

### Monitoring and logging flow

1. Prometheus collects Kubernetes and node metrics.
2. Grafana queries Prometheus to display infrastructure metrics.
3. Grafana Alloy discovers Kubernetes Pods and collects their container logs.
4. Alloy forwards the logs to Loki.
5. Grafana queries Loki to display application and Kubernetes logs.

This provides both metrics-based monitoring and centralised log visibility.

---

## ☁️ AWS Infrastructure

The platform is deployed in AWS using Terraform.

| AWS service | Purpose |
|---|---|
| Amazon VPC | Isolated cloud network |
| Public subnets | Public-facing network infrastructure, including NAT |
| Private subnets | EKS worker nodes and private application resources |
| NAT Gateway | Outbound internet access for private subnet workloads |
| Amazon EKS | Managed Kubernetes control plane |
| Amazon EC2 | Kubernetes worker nodes |
| Amazon ECR | Container image registry |
| Amazon RDS | Managed PostgreSQL database |
| Amazon S3 | Terraform remote state and Loki object storage |
| Amazon EBS | Persistent block storage for monitoring workloads |
| AWS IAM | Identity and access management |
| AWS Secrets Manager | Centralised secret storage |
| Amazon CloudWatch | AWS service monitoring capabilities |

### VPC and networking

The platform uses a dedicated VPC with:

- CIDR range: `10.0.0.0/16`
- Two public subnets.
- Two private subnets.
- One NAT Gateway.
- EKS worker nodes deployed in private subnets.
- Public and private access enabled for the EKS Kubernetes API endpoint.

The private subnets keep application workloads away from direct public exposure.

The NAT Gateway provides outbound connectivity for resources in private subnets when required.

The EKS API endpoint configuration is separate from application traffic: enabling public API endpoint access does not make application Pods publicly accessible.

---

## 🏗️ Infrastructure as Code — Terraform

Terraform manages the AWS infrastructure and supporting platform resources.

The configuration is organised into separate environment and platform directories.

```text
terraform/
├── environments/
│   ├── dev/
│   ├── staging/
│   └── prod/
│
├── modules/
│   └── platform/
│
└── platform/
    └── dev/
        ├── argocd.tf
        ├── external-secrets.tf
        ├── database-bootstrap.tf
        ├── pod-identity.tf
        └── ...
```

The development environment is the implemented deployment. Staging and production directories provide an organisational structure for future expansion; they should not be interpreted as deployed environments.

### Terraform remote state

Terraform state is stored remotely in Amazon S3.

The configuration uses:

- S3 remote state storage.
- Separate state keys for infrastructure and platform resources.
- Native S3 state locking through `use_lockfile = true`.

This keeps Terraform state outside the local development machine and helps prevent concurrent state modifications.

### Why Terraform?

Terraform provides:

- Repeatable infrastructure provisioning.
- Version-controlled infrastructure definitions.
- Consistent resource configuration.
- Dependency management between AWS resources.
- A clear plan and apply workflow.
- Controlled infrastructure destruction.

The infrastructure can be recreated from the Terraform configuration rather than relying on manually created AWS resources.

---

## 🔐 GitHub Actions and AWS OIDC

GitHub Actions automates infrastructure and application workflows.

The project uses OpenID Connect (OIDC) to authenticate GitHub Actions with AWS.

This avoids storing long-lived AWS access keys as GitHub repository secrets.

### GitHub OIDC authentication flow

```mermaid
flowchart TD
    A["GitHub Actions Workflow"] --> B["Request OIDC Token"]
    B --> C["GitHub OIDC Provider"]
    C --> D["AWS IAM Trust Policy"]
    D --> E["Assume IAM Role"]
    E --> F["Temporary AWS Credentials"]
    F --> G["Authorised AWS Services"]
    G --> H["Amazon ECR"]
    G --> I["Terraform Operations"]
```

### How it works

1. A GitHub Actions workflow starts.
2. GitHub issues an OIDC identity token.
3. AWS IAM validates the token against the configured GitHub OIDC provider and role trust policy.
4. AWS returns temporary credentials.
5. The workflow uses those credentials to access authorised AWS services.

The project separates GitHub Actions responsibilities through IAM roles, including application image publishing and Terraform operations.

### Application CI/CD

The application workflow builds and publishes container images to Amazon ECR.

The general flow is:

```mermaid
flowchart TD
    A["Git Push"] --> B["GitHub Actions"]
    B --> C["Build Backend and Frontend Images"]
    C --> D["Authenticate with AWS using OIDC"]
    D --> E["Push Images to Amazon ECR"]
    E --> F["Update Image References in GitOps Configuration"]
    F --> G["Argo CD Detects Git Changes"]
    G --> H["Deploy Updated Workloads to EKS"]
```

Image tags are based on the Git commit SHA, making deployed application versions traceable to source code.

### Infrastructure CI/CD

Terraform workflows support infrastructure planning, applying and destroying.

The workflow separates infrastructure changes from application deployment responsibilities.

A confirmation value is required by the development destroy workflow to reduce the risk of accidental infrastructure deletion.

---

## 🐳 Containerisation and Amazon ECR

The Incident Management application is containerised and published to Amazon ECR.

The project maintains separate repositories for:

- Backend image.
- Frontend image.

Images are built through GitHub Actions and tagged using commit references.

The ECR repositories use immutable image tags and image scanning on push.

This provides:

- Versioned application images.
- Traceability between Git commits and deployments.
- A centralised private image registry.
- Image vulnerability scanning.
- Consistent image references for Kubernetes workloads.

Kubernetes pulls the referenced images from ECR when creating or updating application Pods.

Argo CD manages the Kubernetes manifests; it does not directly deploy images from ECR.

---

## ☸️ Amazon EKS and Kubernetes

Amazon EKS provides the managed Kubernetes control plane.

The cluster runs the application, database bootstrap workload and observability components.

### Kubernetes workloads

The platform includes:

- Frontend Deployment.
- Backend Deployment.
- Kubernetes Services.
- Database namespace and bootstrap Job.
- Monitoring workloads.
- External Secrets Operator.
- Argo CD.

### Kubernetes Services

The frontend and backend use Kubernetes Services for internal communication.

The frontend sends API requests to the backend using the backend Service DNS name.

For example:

```text
incident-backend.incident-management.svc.cluster.local
```

This resolves to the backend Service inside the cluster.

The Service selects the matching backend Pods and distributes traffic to available endpoints.

This means the frontend does not need to know individual Pod IP addresses.

### Why Services?

Pods are temporary and can be replaced. Their IP addresses can change.

Kubernetes Services provide a stable network endpoint for workloads, allowing application components to communicate without depending on individual Pod addresses.

---

## 🔄 GitOps with Argo CD

Argo CD manages application deployment and configuration through GitOps.

Kubernetes manifests are stored in the GitHub repository.

Argo CD monitors the configured Git repository paths and reconciles the cluster against the desired state defined in Git.

### GitOps workflow

```mermaid
flowchart TD
    A["Developer Pushes Changes"] --> B["GitHub Repository"]
    B --> C["Argo CD Detects Changes"]
    C --> D["Root Application"]
    D --> E["Child Applications"]
    E --> F["Kubernetes Manifests"]
    F --> G["EKS Cluster"]
    G --> H["Application and Monitoring Pods"]
    H --> I["Argo CD Reconciliation"]
    I --> C
```

The project uses a root Argo CD Application to manage child Applications.

This provides a central entry point for managing the platform's GitOps applications.

### Benefits

- Git is the source of truth.
- Application configuration is version controlled.
- Deployments are repeatable.
- Configuration drift can be detected and reconciled.
- Automated pruning removes resources no longer defined in Git.
- Self-healing helps restore resources to their declared state.

### Repository structure

```text
gitops/
├── apps/
│   ├── database/
│   └── incident-management/
│
├── argocd/
│   ├── database.yaml
│   ├── incident-management.yaml
│   └── ...
│
├── platform/
│   ├── external-secrets/
│   └── monitoring/
│
└── helm-values/
    └── monitoring/
```

---

## 🔑 Secrets Management and EKS Pod Identity

The project uses AWS Secrets Manager, External Secrets Operator and EKS Pod Identity to manage application secrets.

This avoids placing sensitive values directly inside Kubernetes manifests or Git repositories.

### External Secrets flow

```mermaid
flowchart TD
    A["AWS Secrets Manager"] --> B["External Secrets Operator"]
    C["EKS Pod Identity"] --> D["IAM Role"]
    D --> B
    E["ExternalSecret Resource"] --> B
    B --> F["Kubernetes Secret"]
    F --> G["Application Pod"]
```

### How it works

1. The secret is stored in AWS Secrets Manager.
2. EKS Pod Identity associates the External Secrets Operator ServiceAccount with an IAM role.
3. The IAM role grants the required permissions to retrieve the relevant secret.
4. External Secrets Operator reads the configured ExternalSecret resource.
5. The operator retrieves the secret from AWS Secrets Manager.
6. The operator creates or updates a Kubernetes Secret.
7. The application consumes the Kubernetes Secret.

The application reads the Kubernetes Secret rather than accessing AWS Secrets Manager directly.

### GitHub OIDC versus EKS Pod Identity

These solve different identity problems.

| Identity mechanism | Used by | Purpose |
|---|---|---|
| GitHub OIDC | GitHub Actions | Allows CI/CD workflows to assume AWS IAM roles |
| EKS Pod Identity | Kubernetes workloads | Allows authorised Pods to access AWS services |

The project also uses a separate Pod Identity association for the database bootstrap workload.

This keeps AWS permissions tied to the workload that needs them.

---

## 🗄️ Amazon RDS PostgreSQL

The Incident Management application uses Amazon RDS PostgreSQL for persistent data storage.

The database is hosted separately from the Kubernetes application workloads.

The backend connects to RDS through the private AWS network.

### Database bootstrap

A Kubernetes Job handles database initialisation.

The bootstrap process uses an IAM role associated with its Kubernetes ServiceAccount through EKS Pod Identity.

It retrieves the required database credentials and configures the application database role.

The application role is:

```text
incident_app
```

The database uses IAM database authentication for the application connection.

### Why use RDS instead of a database Pod?

Amazon RDS provides a managed database service.

This separates application compute from database management and avoids making the application responsible for running its own database server inside Kubernetes.

It also demonstrates how Kubernetes workloads can securely connect to managed AWS services.

---

## 📊 Monitoring with Prometheus and Grafana

The project uses Prometheus to collect metrics and Grafana to visualise them.

### Prometheus

Prometheus collects metrics from Kubernetes monitoring components, including:

- Node Exporter.
- Kube State Metrics.

These provide visibility into node-level and Kubernetes object metrics.

### Grafana

Grafana uses Prometheus as its metrics data source.

The custom Kubernetes Observability Dashboard includes:

| Dashboard panel | Purpose |
|---|---|
| Total Kubernetes Pods | Displays the number of Pods |
| Node CPU Usage | Shows node CPU utilisation |
| Node Memory Usage | Shows node memory utilisation |
| Pod Restarts | Highlights container restart activity |
| Application Logs | Displays application logs from Loki |

The dashboard provides a central view of cluster health and application activity.

---

## 📜 Centralised Logging with Grafana Alloy and Loki

The platform uses Grafana Alloy to collect Kubernetes container logs and forward them to Loki.

### Log collection flow

```mermaid
flowchart TD
    A["Application and Kubernetes Pods"] --> B["Container Logs"]
    B --> C["Grafana Alloy"]
    C --> D["Loki"]
    D --> E["Grafana"]
    E --> F["Explore and Query Logs"]
```

### Grafana Alloy

Alloy discovers Kubernetes Pods and collects their container logs.

It forwards the collected logs to Loki using its configured endpoint.

### Loki

Loki stores and indexes log metadata, allowing logs to be queried using LogQL.

The project uses Amazon S3 for Loki object storage and an EBS-backed persistent volume for the Loki workload's persistent storage requirements.

### Example LogQL query

```logql
{instance=~"incident-management/.*"}
```

This filters logs associated with the Incident Management namespace.

### Why centralised logging?

Centralised logging makes it easier to investigate application behaviour without manually checking individual Pods.

It also provides a useful complement to Prometheus metrics.

Metrics help identify that something may be wrong; logs provide additional context about what the application was doing.

---

## 💾 Persistent Storage: EBS and S3

The monitoring stack uses two different AWS storage services for different purposes.

| Storage | Purpose |
|---|---|
| Amazon EBS | Persistent block storage for Kubernetes workloads using PersistentVolumeClaims |
| Amazon S3 | Object storage used by Loki |

### Why EBS?

Container filesystems are not designed to provide durable storage across Pod replacement.

PersistentVolumeClaims allow Kubernetes workloads to request storage independently of their container lifecycle.

The project uses gp3-backed EBS storage for monitoring persistence.

### Why S3?

S3 provides durable object storage.

Loki uses S3 as its object storage backend, separating object storage from the compute running inside the Kubernetes cluster.

---

## 🛡️ Security Considerations

Security is built into several parts of the platform.

| Area | Implementation |
|---|---|
| CI/CD authentication | GitHub OIDC |
| AWS workload identity | EKS Pod Identity |
| Permissions | IAM roles and scoped permissions |
| Application secrets | AWS Secrets Manager |
| Kubernetes secrets | External Secrets Operator |
| Container registry | Private Amazon ECR |
| Image security | ECR scan on push |
| Network isolation | Private subnets for worker nodes and application resources |
| Database | Private RDS connectivity and IAM database authentication |
| Infrastructure state | Remote S3 state with native locking |

The objective is to avoid long-lived AWS credentials, minimise unnecessary secret exposure and separate permissions between workloads.

---

## 🧪 Validation and Demonstration

The platform was validated through infrastructure, deployment, application and observability checks.

The demonstrations included:

- Successful Terraform infrastructure provisioning.
- GitHub Actions CI/CD execution.
- Application images published to Amazon ECR.
- Argo CD Applications reporting Synced and Healthy.
- Frontend dashboard accessible through local port forwarding.
- Backend API successfully processing incident requests.
- Backend database connectivity confirmed.
- Prometheus targets reporting UP.
- Grafana dashboard displaying Kubernetes metrics.
- Alloy collecting application logs.
- Loki storing and serving logs through Grafana Explore.
- Successful Terraform destroy workflow.

### Example application test

The backend API was tested by submitting an incident creation request and confirming a successful HTTP response.

The resulting application activity was also visible through the centralised logging stack.

---

## 🧹 Infrastructure Teardown and Cost Management

The development environment is designed to be destroyed when it is not needed.

This is particularly useful for a portfolio project that does not need to run continuously.

The Terraform destroy workflow includes an explicit confirmation value:

```text
DESTROY-DEV
```

This helps prevent accidental destruction.

The infrastructure and platform Terraform states are separated, allowing the deployment to be managed in distinct stages.

The remote Terraform state and supporting bootstrap resources are maintained separately from the disposable development environment.

**Important:** Destroying the development infrastructure does not mean the Terraform configuration or GitOps repository is deleted. The project can be provisioned again using the committed configuration.

---

## 🚀 Future Roadmap

The current implementation demonstrates an internal Kubernetes application platform with GitOps and observability.

The following enhancements would extend it towards a more production-oriented architecture.

| Enhancement | Purpose |
|---|---|
| AWS Load Balancer Controller | Integrate Kubernetes Ingress with AWS load balancing |
| Application Load Balancer | Provide managed external HTTP/HTTPS access |
| Route 53 | Provide DNS management for the application |
| AWS Certificate Manager | Provide managed TLS certificates |
| Horizontal Pod Autoscaler | Scale workloads based on resource utilisation |
| Alertmanager | Route Prometheus alerts |
| Additional alert rules | Detect application and infrastructure issues |
| High availability improvements | Improve resilience across workloads and infrastructure |
| Automated recovery testing | Validate recovery and rollback behaviour |

### Proposed external access architecture

The current demonstration uses Kubernetes Services and local port forwarding to access internal services.

A future implementation could introduce:

```mermaid
flowchart TD
    A["End Users"] --> B["Route 53 DNS"]
    B --> C["AWS Application Load Balancer"]
    C --> D["Kubernetes Ingress"]
    D --> E["Frontend Service"]
    E --> F["Frontend Pods"]
    F --> G["Backend Service"]
    G --> H["Backend Pods"]
    H --> I["Amazon RDS PostgreSQL"] 
```

This is a proposed enhancement, not part of the current deployed implementation.

---

## 🧰 Technology Stack

| Category | Technology |
|---|---|
| Cloud | AWS |
| Infrastructure as Code | Terraform |
| CI/CD | GitHub Actions |
| CI/CD authentication | GitHub OIDC |
| Containerisation | Docker |
| Container registry | Amazon ECR |
| Container orchestration | Amazon EKS |
| GitOps | Argo CD |
| Secrets management | AWS Secrets Manager |
| Kubernetes secrets integration | External Secrets Operator |
| Workload identity | EKS Pod Identity |
| Database | Amazon RDS PostgreSQL |
| Metrics | Prometheus |
| Dashboards | Grafana |
| Log collection | Grafana Alloy |
| Log storage and querying | Loki |
| Persistent block storage | Amazon EBS gp3 |
| Object storage | Amazon S3 |

---

## 🎯 Project Outcomes

This project demonstrates practical experience across several areas of cloud and DevOps engineering:

- Designing and provisioning AWS infrastructure using Terraform.
- Structuring infrastructure into reusable and maintainable configurations.
- Automating infrastructure workflows using GitHub Actions.
- Implementing keyless CI/CD authentication with GitHub OIDC.
- Building and publishing Docker images to Amazon ECR.
- Deploying and managing applications on Amazon EKS.
- Implementing GitOps using Argo CD.
- Managing AWS secrets through External Secrets Operator.
- Using EKS Pod Identity to grant workloads AWS permissions.
- Connecting Kubernetes applications to Amazon RDS.
- Monitoring Kubernetes infrastructure using Prometheus and Grafana.
- Collecting and querying container logs using Alloy and Loki.
- Managing persistent storage with EBS and S3.
- Controlling cloud costs through repeatable infrastructure teardown.

The result is a reproducible cloud-native platform that brings together infrastructure automation, secure workload identity, GitOps delivery and observability.

---

## 👨‍💻 Author

**Toga Mkandawire**

AWS Solutions Architect | MSc Management Information Systems

GitHub: [Toga-Labs](https://github.com/Toga-Labs)
