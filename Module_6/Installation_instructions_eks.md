# EKS Installation

**The target:** Deploy an Amazon EKS cluster and a single worker node using Terraform (eks/main.tf). In this lab exercise the default VPC is used.    

**Prerequisites:**   
- A Linux workstation with the required tools installed and configured, including Terraform, kubectl, AWS CLI, AWS credentials and SSH access.  
- The ```kubeadm``` based Kubernetes installation and related EC2 instances have been deleted. Also the old ```main.tf``` and ```terraform.tfstate``` from the workstation are deleted.    

In the **workstation**:  
1. Create a new directory for terraform files: ```mkdir terraform```    
2. Go to this directory: ```cd terraform```  
3. Open the Nano editor: ```nano ~/terraform/main.tf```  
4. Copy the contents of the ```eks/main.tf``` into the editor.  
5. Modify AWS subnets to match your lab environment. Use AWS CLI to list the subnets in the default VPC. Here is an example:  
```
VPC=$(aws ec2 describe-vpcs --filters Name=is-default,Values=true --query 'Vpcs[0].VpcId' --output text)

echo $VPC
vpc-06d2cefee905eef87

aws ec2 describe-subnets --filters Name=vpc-id,Values=$VPC --query 'Subnets[*].[SubnetId,AvailabilityZone,CidrBlock]' --output table
--------------------------------------------------------------
|                       DescribeSubnets                      |
+---------------------------+-------------+------------------+
|  subnet-08fc0e3fff6fe0fd5 |  us-east-1e |  172.31.48.0/20  |
|  subnet-024d217e02ccd5a93 |  us-east-1d |  172.31.80.0/20  |
|  subnet-0a3e04b4bf3aef414 |  us-east-1a |  172.31.16.0/20  |
|  subnet-080af31fa4c0aa6fb |  us-east-1c |  172.31.0.0/20   |
|  subnet-06021de0ae39a6977 |  us-east-1b |  172.31.32.0/20  |
|  subnet-0df47c0f1ca863f36 |  us-east-1f |  172.31.64.0/20  |
+---------------------------+-------------+-------------------

```
**Notice1:** The default VPC id and subnet ids are specific to each lab environment. Check always that the correct values are used in terraform ```main.tf```.  
**Notice2:** Sometimes terraform may give an error because of unsupported availability zone. In this case change another availability zone into the terraform code and try again. 
```
aws_eks_cluster.eks: Creating...

│ Error: creating EKS Cluster (k8s-course-eks): operation error EKS: CreateCluster, https response error StatusCode: 400, RequestID: b6767533-651e-427c-833f-becc5489a396,
UnsupportedAvailabilityZoneException: Cannot create cluster 'k8s-course-eks' because EKS does not support creating control plane instances in us-east-1e, the targeted
availability zone. Retry cluster creation using control plane subnets that span at least two of these availability zones: us-east-1a, us-east-1b, us-east-1c, us-east-1d,
us-east-1f. Note, post cluster creation, you can run worker nodes in separate subnets/availability zones from control plane subnets/availability zones passed during cluster creation
```
6. save the file and exit nano.  
7. Run the following commands:  
```
terraform init
terraform plan
terraform apply
```
If terraform apply gives an error  
```
│ Error: creating EKS Access Entry (k8s-course-eks:arn:aws:iam::975050003114:role/LabRole): operation error EKS: CreateAccessEntry, https response error StatusCode: 409,
RequestID: 200ee252-ed85-40c6-884d-9246b66a40ae, ResourceInUseException: The specified access entry resource is already in use on this cluster.
│
│   with aws_eks_access_entry.labrole,
│   on main.tf line 109, in resource "aws_eks_access_entry" "labrole":
│  109: resource "aws_eks_access_entry" "labrole" {
```
this is because the access entry already exists. This can be checked with command: 
```
aws eks list-access-entries --cluster-name k8s-course-eks
{
    "accessEntries": [
        "arn:aws:iam::975050003114:role/LabRole",
        "arn:aws:iam::975050003114:role/aws-service-role/eks.amazonaws.com/AWSServiceRoleForAmazonEKS"
    ]
}
```
If the access entry exists the error can be ignored.  

8. Check from AWS console that EKS cluster is being created. This procedure takes about 10 minutes.

<img src="../pictures/eks-console.png" width="1000">

9. When EKS is succesfully installed, configure ```kubectl``` to access the created cluster ```k8s-course-eks``` using AWS credentials:
```
aws eks update-kubeconfig --name k8s-course-eks
Added new context arn:aws:eks:us-east-1:975050003114:cluster/k8s-course-eks to /home/admin/.kube/config

kubectl get nodes
NAME                            STATUS   ROLES    AGE   VERSION
ip-172-31-17-142.ec2.internal   Ready    <none>   22m   v1.37.1-eks-9adbfea
```
