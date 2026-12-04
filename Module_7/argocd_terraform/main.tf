terraform {
  required_version = ">= 1.5"

  #backend "s3" {
  #  bucket = "k8s-course-terraform-state-123456"
  #  key    = "argocd/terraform.tfstate"
  #  region = "us-east-1"
  #}

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.30"
    }

    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.14"
    }
  }
}

provider "kubernetes" {
  config_path = "~/.kube/config"
}

provider "helm" {
  kubernetes {
    config_path = "~/.kube/config"
  }
}

#################################################
# ARGOCD NAMESPACE
#################################################

resource "kubernetes_namespace" "argocd" {
  metadata {
    name = "argocd"
  }
}

#################################################
# ARGOCD HELM INSTALL  
#################################################

resource "helm_release" "argocd" {
  name      = "argocd"
  namespace = "argocd"

  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"

  set {
    name  = "server.service.type"
    value = "LoadBalancer"
  }

  depends_on = [
    kubernetes_namespace.argocd
  ]
}

#################################################
# OUTPUTS
#################################################

output "argocd_namespace" {
  value = kubernetes_namespace.argocd.metadata[0].name
}
