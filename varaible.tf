variable "ami_id" {
  description = "The AMI ID to use for the EC2 instance"

}

variable "instance_type" {
  description = "The type of EC2 instance to create"

}
variable "cidr" {
  description = "The CIDR block for the VPC"

}
variable "cidr_ssh" {
  description = "The CIDR block for SSH access"

}