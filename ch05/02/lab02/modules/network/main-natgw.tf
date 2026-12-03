resource "aws_eip" "this" {
  # 어디에 쓸지.. 
  domain = "vpc"

  tags = {
    Name = "${local.namespace}-eip-${local.natgw.name}"
  }
}

resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.this.id
  subnet_id     = aws_subnet.public_0.id

  tags = {
    Name = "${local.namespace}-natgw-${local.natgw.name}"
  }
}