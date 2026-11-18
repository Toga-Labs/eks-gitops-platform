
# PostgreSQL security group using the official security-group module
module "postgres_security_group" {
  source  = "terraform-aws-modules/security-group/aws//modules/postgresql"
  version = "6.0.0"

  name        = "${var.cluster_name}-postgres-sg"
  description = "Allow PostgreSQL access from EKS worker nodes"
  vpc_id      = module.vpc.vpc_id

  # Only allow PostgreSQL connections from EKS worker nodes
  ingress_referenced_security_group_id = {
    eks_nodes = module.eks.node_security_group_id
  }

  tags = {
    Project     = "eks-gitops-platform"
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}


# PostgreSQL database using the official RDS module
module "postgres" {
  source  = "terraform-aws-modules/rds/aws"
  version = "7.2.2"

  identifier = "${var.cluster_name}-postgres"

  engine            = "postgres"
  engine_version    = "17"
  instance_class    = "db.t3.micro"
  family            = "postgres17"
  allocated_storage = 20
  storage_type      = "gp3"
  storage_encrypted = true

  db_name  = "incidentdb"
  username = "dbadmin"
  port     = 5432

  manage_master_user_password = true

  create_db_subnet_group          = true
  db_subnet_group_name            = "${var.cluster_name}-db-subnet-group"
  db_subnet_group_use_name_prefix = false
  subnet_ids                      = module.vpc.private_subnets

  vpc_security_group_ids = [
    module.postgres_security_group.id
  ]

  publicly_accessible = false
  multi_az            = false

  iam_database_authentication_enabled = true

  backup_retention_period = 1
  skip_final_snapshot     = true

  tags = {
    Project     = "eks-gitops-platform"
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
