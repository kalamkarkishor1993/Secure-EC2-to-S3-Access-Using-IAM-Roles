# main.tf

provider "aws" {
  region = "ap-south-1"
}

# S3 bucket
resource "aws_s3_bucket" "demo_bucket" {
  bucket = "kishor-iam-demo-bucket-tf-2026"
}

# Trust policy - who can assume this role
data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

# The role itself
resource "aws_iam_role" "ec2_s3_role" {
  name               = "EC2-S3-ReadOnly-Role-TF"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

# Least-privilege policy - scoped to ONLY this bucket, not all S3
data "aws_iam_policy_document" "s3_scoped_access" {
  statement {
    actions = [
      "s3:GetObject",
      "s3:ListBucket"
    ]
    resources = [
      aws_s3_bucket.demo_bucket.arn,
      "${aws_s3_bucket.demo_bucket.arn}/*"
    ]
  }
}

resource "aws_iam_policy" "s3_scoped_policy" {
  name   = "S3-Scoped-ReadOnly-Policy"
  policy = data.aws_iam_policy_document.s3_scoped_access.json
}

resource "aws_iam_role_policy_attachment" "attach_scoped_policy" {
  role       = aws_iam_role.ec2_s3_role.name
  policy_arn = aws_iam_policy.s3_scoped_policy.arn
}

# Instance profile - the bridge between EC2 and the Role
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "EC2-S3-Instance-Profile"
  role = aws_iam_role.ec2_s3_role.name
}

# EC2 instance using the role
resource "aws_instance" "demo_instance" {
  ami                  = "ami-09d88f7c4c272b0c5" # Amazon Linux 2023, ap-south-1 - verify current AMI
  instance_type        = "t2.micro"
  iam_instance_profile = aws_iam_instance_profile.ec2_profile.name

  tags = {
    Name = "iam-role-demo-instance"
  }
}