provider "aws" {
  region = "us-east-1"

}
resource "aws_key_pair" "key_pair" {
  key_name   = "terraform_demo"
  public_key = file("${pathexpand("~/.ssh/id_rsa.pub")}")

}
resource "aws_vpc" "myvpc" {
  cidr_block = var.cidr
  tags = {
    Name = "fastapiproject-vpc"
  }

}
resource "aws_subnet" "mysubnet" {
  vpc_id     = aws_vpc.myvpc.id
  cidr_block = "10.0.1.0/24"
  tags = {
    Name = "fastapiproject-subnet"
  }
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true
}
resource "aws_internet_gateway" "myigw" {
  vpc_id = aws_vpc.myvpc.id
  tags = {
    Name = "fastapiproject-igw"
  }

}
resource "aws_route_table" "myroutetable" {
  vpc_id = aws_vpc.myvpc.id
  tags = {
    Name = "fastapiproject-routetable"
  }
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.myigw.id
  }

}
resource "aws_route_table_association" "myroutetableassociation" {
  subnet_id      = aws_subnet.mysubnet.id
  route_table_id = aws_route_table.myroutetable.id
}
resource "aws_security_group" "mysecuritygroup" {
  name        = "fastapiproject-sg"
  description = "Security group for FastAPI project"
  vpc_id      = aws_vpc.myvpc.id
  ingress {
    description = "Allow HTTP traffic"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]

  }
  ingress {
    description = "Allow SSH traffic"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.cidr_ssh
  }
  ingress {
    description = "Allow traffic for FastAPI application"
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = {
    Name = "fastapiproject-sg"
  }
}


resource "aws_instance" "fastapiproject-server" {
  ami           = var.ami_id
  instance_type = var.instance_type
  tags = {
    Name = "fastapiproject-server"
  }
  key_name               = aws_key_pair.key_pair.key_name
  subnet_id              = aws_subnet.mysubnet.id
  vpc_security_group_ids = [aws_security_group.mysecuritygroup.id]


  connection {
    host        = self.public_ip
    type        = "ssh"
    user        = "ubuntu"
    private_key = file("${pathexpand("~/.ssh/id_rsa")}")

  }


  provisioner "file" {
    source      = "app.py"
    destination = "/home/ubuntu/app.py"
  }
  provisioner "remote-exec" {
    inline = [
      "sleep 30",
      "sudo apt update -y",
      "sudo apt install python3-pip python3-venv -y",

      "python3 -m venv /home/ubuntu/venv || true",

      "/home/ubuntu/venv/bin/pip install --upgrade pip",
      "/home/ubuntu/venv/bin/pip install fastapi uvicorn",

      "cd /home/ubuntu",


      "pkill -f uvicorn || true",


      "nohup /home/ubuntu/venv/bin/uvicorn app:app --host 0.0.0.0 --port 8000 > output.log 2>&1 &",


      "sleep 5",
      "cat output.log"
    ]
  }
  associate_public_ip_address = true
}