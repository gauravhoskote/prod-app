output "vpc_id" {
  value = aws_vpc.this.id
}

output "cidr_block" {
  value = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  value = [for idx in sort(keys(local.az_by_index)) : aws_subnet.public[idx].id]
}

output "private_subnet_ids" {
  value = [for idx in sort(keys(local.az_by_index)) : aws_subnet.private[idx].id]
}

output "nat_gateway_ids" {
  value = [for k in sort(keys(aws_nat_gateway.this)) : aws_nat_gateway.this[k].id]
}
