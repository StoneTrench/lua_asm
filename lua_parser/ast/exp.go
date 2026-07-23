package ast

import p "github.com/StoneTrench/lua_asm/parser"

type IExp interface {
	INode
	exp()
}

type IVarr interface {
	IExp
	varr()
}

type ExpNil struct {
	Span p.Span
}

func (*ExpNil) node() {}
func (*ExpNil) exp()  {}
func (n *ExpNil) GetSpan() p.Span {
	return n.Span
}

type ExpBool struct {
	Span  p.Span
	Value bool
}

func (*ExpBool) node() {}
func (*ExpBool) exp()  {}
func (n *ExpBool) GetSpan() p.Span {
	return n.Span
}

type ExpNumeral struct {
	Span  p.Span
	Kind  string
	Value string
}

func (*ExpNumeral) node() {}
func (*ExpNumeral) exp()  {}
func (n *ExpNumeral) GetSpan() p.Span {
	return n.Span
}

type ExpString struct {
	Span  p.Span
	Kind  string
	Value string
}

func (*ExpString) node() {}
func (*ExpString) exp()  {}
func (n *ExpString) GetSpan() p.Span {
	return n.Span
}

type ExpVararg struct {
	Span p.Span
}

func (*ExpVararg) node() {}
func (*ExpVararg) exp()  {}
func (n *ExpVararg) GetSpan() p.Span {
	return n.Span
}

type ExpFunctionDef struct {
	Span       p.Span
	Params     []string
	HasVararg  bool
	VarargName string
	Block      *NodeBlock
}

func (*ExpFunctionDef) node() {}
func (*ExpFunctionDef) exp()  {}
func (n *ExpFunctionDef) GetSpan() p.Span {
	return n.Span
}

type ExpName struct {
	Span p.Span
	Name string
}

func (*ExpName) node() {}
func (*ExpName) exp()  {}
func (*ExpName) varr() {}
func (n *ExpName) GetSpan() p.Span {
	return n.Span
}

type ExpTableConstructor struct {
	Span        p.Span
	ArrayFields []IExp
	MapFields   [][2]IExp
	NameFields  []struct {
		Key string
		Exp IExp
	}
}

func (*ExpTableConstructor) node() {}
func (*ExpTableConstructor) exp()  {}
func (n *ExpTableConstructor) GetSpan() p.Span {
	return n.Span
}

type ExpIndex struct {
	Span   p.Span
	Prefix IExp
	Name   string
}

func (*ExpIndex) node() {}
func (*ExpIndex) exp()  {}
func (*ExpIndex) varr() {}
func (n *ExpIndex) GetSpan() p.Span {
	return n.Span
}

type ExpIndexExp struct {
	Span   p.Span
	Prefix IExp
	Index  IExp
}

func (*ExpIndexExp) node() {}
func (*ExpIndexExp) exp()  {}
func (*ExpIndexExp) varr() {}
func (n *ExpIndexExp) GetSpan() p.Span {
	return n.Span
}

type ExpMethodCall struct {
	Span   p.Span
	Prefix IExp
	Name   string
	Args   []IExp
}

func (*ExpMethodCall) node() {}
func (*ExpMethodCall) stat() {}
func (*ExpMethodCall) exp()  {}
func (n *ExpMethodCall) GetSpan() p.Span {
	return n.Span
}

type ExpFunctionCall struct {
	Span   p.Span
	Prefix IExp
	Args   []IExp
}

func (*ExpFunctionCall) node() {}
func (*ExpFunctionCall) stat() {}
func (*ExpFunctionCall) exp()  {}
func (n *ExpFunctionCall) GetSpan() p.Span {
	return n.Span
}

type ExpBinop struct {
	Span     p.Span
	Left     IExp
	Right    IExp
	Operator string
}

func (*ExpBinop) node() {}
func (*ExpBinop) exp()  {}
func (n *ExpBinop) GetSpan() p.Span {
	return n.Span
}

type ExpUnop struct {
	Span     p.Span
	Right    IExp
	Operator string
}

func (*ExpUnop) node() {}
func (*ExpUnop) exp()  {}
func (n *ExpUnop) GetSpan() p.Span {
	return n.Span
}
