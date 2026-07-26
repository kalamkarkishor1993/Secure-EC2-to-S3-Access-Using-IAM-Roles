# oidc.tf

# GitHub's OIDC provider (one per AWS account, not per repo)
resource "aws_iam_openid_connect_provider" "github" {
  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1"]
}

# Trust policy - who can assume this role
data "aws_iam_policy_document" "github_trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:kalamkarkishor1993/Secure-EC2-to-S3-Access-Using-IAM-Roles:*"]
    }
  }
}

# The IAM role GitHub Actions will assume
resource "aws_iam_role" "github_actions" {
  name               = "TerraformGitHubRole"
  assume_role_policy = data.aws_iam_policy_document.github_trust.json
}

# Permissions this role gets (broad for now - tighten later)
resource "aws_iam_role_policy_attachment" "github_actions_permissions" {
  role       = aws_iam_role.github_actions.name
  policy_arn = "arn:aws:iam::aws:policy/PowerUserAccess"
}

output "github_actions_role_arn" {
  value = aws_iam_role.github_actions.arn
}