# EKS Installation

The target: Deploy an Amazon EKS cluster and a single worker node using Terraform (eks/main.tf).   

Prerequisites: A Linux workstation with the required tools installed and configured, including Terraform, kubectl, the AWS CLI, and SSH access.  

In the workstation:  
- Create a new directory for terraform files: mkdir terraform
- Go to this directory: cd terraform
- Open the Nano editor: nano ~/terraform/main.tf
- Copy the contents of the eks/main.tf into the editor, save the file and exit nano.

Notice: if you have the terraform directory and main.tf used to create EC2 instances for ```kubeadm``` installation, remove the old main.tf.  

Run the following commands:
```
terraform init
terraform plan
terraform apply
```
Check from AWS console that EKS cluster is being created. This procedure takes about 10 minutes.  
