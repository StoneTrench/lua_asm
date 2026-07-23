package ast

import p "github.com/StoneTrench/lua_asm/parser"

type IStat interface {
	INode
	stat()
}

type StatRet struct {
	Span p.Span
	Exp  []IExp
}

func (*StatRet) node() {}
func (*StatRet) stat() {}
func (n *StatRet) GetSpan() p.Span {
	return n.Span
}

type StatNop struct {
	Span p.Span
}

func (*StatNop) node() {}
func (*StatNop) stat() {}
func (n *StatNop) GetSpan() p.Span {
	return n.Span
}

type StatAssign struct {
	Span p.Span
	Varr []IVarr
	Exp  []IExp
}

func (*StatAssign) node() {}
func (*StatAssign) stat() {}
func (n *StatAssign) GetSpan() p.Span {
	return n.Span
}

type StatLabel struct {
	Span p.Span
	Name string
}

func (*StatLabel) node() {}
func (*StatLabel) stat() {}
func (n *StatLabel) GetSpan() p.Span {
	return n.Span
}

type StatBreak struct {
	Span p.Span
}

func (*StatBreak) node() {}
func (*StatBreak) stat() {}
func (n *StatBreak) GetSpan() p.Span {
	return n.Span
}

type StatGoto struct {
	Span p.Span
	Name string
}

func (*StatGoto) node() {}
func (*StatGoto) stat() {}
func (n *StatGoto) GetSpan() p.Span {
	return n.Span
}

type StatDo struct {
	Span  p.Span
	Block *NodeBlock
}

func (*StatDo) node() {}
func (*StatDo) stat() {}
func (n *StatDo) GetSpan() p.Span {
	return n.Span
}

type StatWhile struct {
	Span  p.Span
	Cond  IExp
	Block *NodeBlock
}

func (*StatWhile) node() {}
func (*StatWhile) stat() {}
func (n *StatWhile) GetSpan() p.Span {
	return n.Span
}

type StatRepeat struct {
	Span  p.Span
	Cond  IExp
	Block *NodeBlock
}

func (*StatRepeat) node() {}
func (*StatRepeat) stat() {}
func (n *StatRepeat) GetSpan() p.Span {
	return n.Span
}

type StatIf struct {
	Span p.Span
	If   []StatIfSub
	Else *NodeBlock
}

type StatIfSub struct {
	Cond  IExp
	Block *NodeBlock
}

func (*StatIf) node() {}
func (*StatIf) stat() {}
func (n *StatIf) GetSpan() p.Span {
	return n.Span
}

type StatFori struct {
	Span  p.Span
	Name  string
	Exp1  IExp
	Exp2  IExp
	Exp3  IExp
	Block *NodeBlock
}

func (*StatFori) node() {}
func (*StatFori) stat() {}
func (n *StatFori) GetSpan() p.Span {
	return n.Span
}

type StatForiter struct {
	Span  p.Span
	Name  []string
	Exp   []IExp
	Block *NodeBlock
}

func (*StatForiter) node() {}
func (*StatForiter) stat() {}
func (n *StatForiter) GetSpan() p.Span {
	return n.Span
}

type StatFuncdef struct {
	Span     p.Span
	Local    bool
	Name     []string
	HasColon bool
	Body     *ExpFunctionDef
}

func (*StatFuncdef) node() {}
func (*StatFuncdef) stat() {}
func (n *StatFuncdef) GetSpan() p.Span {
	return n.Span
}

type StatDeclare struct {
	Span  p.Span
	Local bool
	Name  []string
	Exp   []IExp
}

func (*StatDeclare) node() {}
func (*StatDeclare) stat() {}
func (n *StatDeclare) GetSpan() p.Span {
	return n.Span
}
