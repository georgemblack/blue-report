# The cluster the engine runs in, with Fargate and Fargate Spot capacity.
resource "aws_ecs_cluster" "blue_report" {
  name = "blue-report"
}

resource "aws_ecs_cluster_capacity_providers" "blue_report" {
  cluster_name = aws_ecs_cluster.blue_report.name
  capacity_providers = [
    "FARGATE",
    "FARGATE_SPOT",
  ]

  default_capacity_provider_strategy {
    capacity_provider = "FARGATE"
  }
}
