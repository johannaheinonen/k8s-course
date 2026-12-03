terraform {
  required_version = ">= 1.5"

  #backend "s3" {
  #  bucket = "k8s-course-terraform-state-123456"
  #  key    = "eks/terraform.tfstate"
  #  region = "us-east-1"
  #}

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

#################################################
# CURRENT ACCOUNT
#################################################

data "aws_caller_identity" "current" {}

locals {
  lab_role_arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/LabRole"
}


#################################################
# EXISTING SUBNETS
#################################################

data "aws_subnet" "eks_a" {
  id = "subnet-xxxxxxxxxxxxxxxxx" # Add subnet id here
}

data "aws_subnet" "eks_b" {
  id = "subnet-xxxxxxxxxxxxxxxxx" # Add subnet id here from different AZ
}

#################################################
# EKS CLUSTER
#################################################

resource "aws_eks_cluster" "eks" {
  name     = "k8s-course-eks"
  role_arn = local.lab_role_arn

  version = "1.37"

  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }


  tags = {
    Environment = "course"
  }

  vpc_config {
    subnet_ids = [
      data.aws_subnet.eks_a.id,
      data.aws_subnet.eks_b.id
    ]

    endpoint_public_access  = true
    endpoint_private_access = false
  }
}

#################################################
# MANAGED NODE GROUP
#################################################

resource "aws_eks_node_group" "workers" {
  cluster_name    = aws_eks_cluster.eks.name
  node_group_name = "workers"

  node_role_arn = local.lab_role_arn

  subnet_ids = [
      data.aws_subnet.eks_a.id,
      data.aws_subnet.eks_b.id
    ]

  instance_types = ["t3.medium"]

  scaling_config {
    desired_size = 1
    min_size     = 1
    max_size     = 1
  }

  depends_on = [
    aws_eks_cluster.eks
  ]
}


#################################################
# EKS ACCESS ENTRY FOR LABROLE
#################################################

resource "aws_eks_access_entry" "labrole" {
  cluster_name  = aws_eks_cluster.eks.name
  principal_arn = local.lab_role_arn
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "labrole_admin" {
  cluster_name  = aws_eks_cluster.eks.name
  principal_arn = local.lab_role_arn

  policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }

  depends_on = [
    aws_eks_access_entry.labrole
  ]
}


#################################################
# OUTPUTS
#################################################

output "cluster_name" {
  value = aws_eks_cluster.eks.name
}

output "cluster_endpoint" {
  value = aws_eks_cluster.eks.endpoint
}
