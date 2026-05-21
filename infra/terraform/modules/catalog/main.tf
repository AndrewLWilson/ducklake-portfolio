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

resource "aws_rds_cluster" "this" {
  cluster_identifier = "${var.name_prefix}-catalog"
  engine             = "aurora-postgresql"
  engine_mode        = "provisioned"
  engine_version     = var.engine_version
  database_name      = var.database_name

  master_username             = var.master_username
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.this.id]

  storage_encrypted   = true
  deletion_protection = var.deletion_protection

  backup_retention_period      = var.backup_retention_days
  preferred_backup_window      = "07:00-08:00"
  preferred_maintenance_window = "sun:08:30-sun:09:30"

  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.name_prefix}-catalog-final"

  serverlessv2_scaling_configuration {
    min_capacity             = var.min_acu
    max_capacity             = var.max_acu
    seconds_until_auto_pause = var.seconds_until_auto_pause
  }
}

resource "aws_rds_cluster_instance" "this" {
  identifier          = "${var.name_prefix}-catalog-1"
  cluster_identifier  = aws_rds_cluster.this.id
  instance_class      = "db.serverless"
  engine              = aws_rds_cluster.this.engine
  engine_version      = aws_rds_cluster.this.engine_version
  publicly_accessible = false
}
