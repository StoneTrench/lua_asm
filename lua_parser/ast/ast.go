package ast

import (
	p "github.com/StoneTrench/lua_asm/parser"
)

type INode interface {
	GetSpan() p.Span
	node()
}

type NodeBlock struct {
	Span  p.Span
	Stats []IStat
}

func (*NodeBlock) node() {}
func (n *NodeBlock) GetSpan() p.Span {
	return n.Span
}
