resource "aws_db_subnet_group" "this" {
  name       = "${var.name_prefix}-catalog"
  subnet_ids = var.subnet_ids

  tags = { Name = "${var.name_prefix}-catalog-subnet-group" }
}

resource "aws_security_group" "this" {
  name        = "${var.name_prefix}-catalog"
  description = "Postgres 5432 ingress for the DuckLake catalog."
  vpc_id      = var.vpc_id

  tags = { Name = "${var.name_prefix}-catalog-sg" }
}

resource "aws_vpc_security_group_ingress_rule" "cidr" {
  for_each = toset(var.allowed_ingress_cidr_blocks)

  security_group_id = aws_security_group.this.id
  cidr_ipv4         = each.value
  from_port         = 5432
  to_port           = 5432
  ip_protocol       = "tcp"
  description       = "Postgres from ${each.value}"
}

resource "aws_vpc_security_group_ingress_rule" "sg" {
  for_each = toset(var.allowed_ingress_security_group_ids)

  security_group_id            = aws_security_group.this.id
  referenced_security_group_id = each.value
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
  description                  = "Postgres from SG ${each.value}"
}

# Plain RDS PostgreSQL (not Aurora Serverless v2 as plan §1.2 originally
# called for). Pivoted because Aurora on AWS Free Tier requires the
# `WithExpressConfiguration` API parameter, which Terraform's AWS provider
# does not expose as of v5.100. Trade-off: lose scale-to-zero. Recovery:
# db.t3.micro is free for the first 750 hrs/mo across the free-tier window,
# so the practical cost difference is zero.
resource "aws_db_instance" "this" {
  identifier     = "${var.name_prefix}-catalog"
  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  allocated_storage = var.allocated_storage
  storage_type      = var.storage_type
  storage_encrypted = true

  db_name                     = var.database_name
  username                    = var.master_username
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.this.id]
  publicly_accessible    = false
  multi_az               = false

  backup_retention_period = var.backup_retention_days
  backup_window           = "07:00-08:00"
  maintenance_window      = "sun:08:30-sun:09:30"

  auto_minor_version_upgrade = true
  apply_immediately          = false

  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.name_prefix}-catalog-final"
  deletion_protection       = var.deletion_protection
}
