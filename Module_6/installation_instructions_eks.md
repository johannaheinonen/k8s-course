# EKS Installation

The target: Deploy an Amazon EKS cluster and a single worker node using Terraform.  

Prerequisites: A Linux workstation with the required tools installed and configured, including Terraform, kubectl, the AWS CLI, and SSH access.

Steps:


Use terraform (eks/main.tf) to create EKS. 
In the workstation:
Create a new directory for terraform files: mkdir terraform
Go to this directory: cd terraform
Open the Nano editor: nano ~/terraform/main.tf
Copy the contents of the main.tf into the editor, save the file and exit nano.
Run the following commands:
terraform init
terraform plan
terraform apply
