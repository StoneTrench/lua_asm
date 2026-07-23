package main

import (
	"fmt"
	"os"
	"strings"

	"github.com/StoneTrench/lua_asm/lua_parser"
	lib "github.com/StoneTrench/lua_asm/parser"
	"github.com/davecgh/go-spew/spew"
)

const REG_RPC = "_regs[1]"
const REG_RSP = "_regs[2]"
const REG_RBP = "_regs[3]"

type TokenKind = lua_parser.TokenKind

func main() {
	data, err := os.ReadFile("./lua/vm.lua")
	if err != nil {
		panic(err)
	}

	file, err := os.Create("ast_dump.tree")
	if err != nil {
		panic(err)
	}

	tokens, err := lua_parser.LuaLexer(string(data))
	if err != nil {
		panic(err)
	}
	for _, v := range tokens {
		fmt.Fprintf(file, "%s: % 10s : %s\n", v.Span.String(), v.Kind.String(), v.Body)
	}

	err = file.Sync()
	if err != nil {
		panic(err)
	}

	a, err := lua_parser.LuaBuildAST(tokens)
	if err != nil {
		panic(err)
	}

	spew.Fdump(file, a)
	file.Close()

	return

	p := lib.ParserState[TokenKind]{
		Index:  0,
		Tokens: tokens,
	}

	parts := parse_parts(&p)

	lua_chunk := strings.Builder{}

	// fmt.Fprintf(&lua_chunk, "local dispatch = {")
	for instr, p := range parts {
		fmt.Printf("%s = %d,\n", p.Name, instr)

		if instr > 0 {
			lua_chunk.WriteString("else")
		}
		fmt.Fprintf(&lua_chunk, "if _i == %d then --[[%s]]\n", instr, p.Name)
		// fmt.Fprintf(&lua_chunk, "[%d] = function () --[[%s]]", instr, p.Name)

		for i, a := range p.Args {
			if a != "_" && len(a) > 0 {
				offst := ""
				if i > 0 {
					offst = fmt.Sprintf(" + %d", i)
				}
				fmt.Fprintf(&lua_chunk, "%s = _instr_list[_rpc%s];", a, offst)
			}
		}
		if len(p.Args) > 0 {
			fmt.Fprintf(&lua_chunk, "%s = _rpc + %d;", REG_RPC, len(p.Args))
		} else {
			fmt.Fprintf(&lua_chunk, "%s = _rpc;", REG_RPC)
		}

		for _, b := range p.Body {
			fmt.Fprintf(&lua_chunk, "\n%s", compile_expr(b))
		}

		// fmt.Fprintf(&lua_chunk, "end,")
	}
	// fmt.Fprintf(&lua_chunk, "}")
	lua_chunk.WriteString("else error('Invalid instruction ' .. tostring(_i))")
	lua_chunk.WriteString("\nend;")

	fmt.Print(lua_chunk.String())
}

func compile_expr(node AST_Expr) string {

	lua_chunk := strings.Builder{}
	if node.Call != nil {
		assign := node.Call.Assign
		has_assign := len(assign) > 0
		args := make([]string, len(node.Call.Args))
		for i, a := range node.Call.Args {
			args[i] = compile_expr(a)
		}

		writeExpr := func(expr string) {
			if has_assign {
				fmt.Fprintf(&lua_chunk, "%s = %s;", assign, expr)
			} else {
				lua_chunk.WriteString(expr)
			}
		}

		switch node.Call.Call {
		case "prg_pop":
			panic("prg_pop is no longer supported")

		case "ret":
			if args[0] == "__HALT" {
				fmt.Fprintf(&lua_chunk, "break;")
			}

		case "bool_to_num":
			writeExpr(fmt.Sprintf("(%s) and 1 or 0", args[0]))

		case "add", "sub", "mul", "div", "eq", "neq", "gt", "lt", "gte", "lte":
			ops := map[string]string{
				"add": "+",
				"sub": "-",
				"mul": "*",
				"div": "/",

				"eq":  "==",
				"neq": "~=",
				"gt":  ">",
				"lt":  "<",
				"gte": ">=",
				"lte": "<=",
			}
			writeExpr(fmt.Sprintf("%s %s %s", args[0], ops[node.Call.Call], args[1]))

		case "reg_set":
			switch args[0] {
			case "__RPC":
				fmt.Fprintf(&lua_chunk, "%s = %s;", REG_RPC, args[1])
			case "__RSP":
				fmt.Fprintf(&lua_chunk, "%s = %s;", REG_RSP, args[1])
			case "__RBP":
				fmt.Fprintf(&lua_chunk, "%s = %s;", REG_RBP, args[1])
			default:
				fmt.Fprintf(&lua_chunk, "_regs[%s] = %s;", args[0], args[1])
			}

		case "reg_get":
			switch args[0] {
			case "__RPC":
				writeExpr(REG_RPC)
			case "__RSP":
				writeExpr(REG_RSP)
			case "__RBP":
				writeExpr(REG_RBP)
			default:
				writeExpr(fmt.Sprintf("_regs[%s]", args[0]))
			}

		case "reg_inc":
			switch args[0] {
			case "__RPC":
				fmt.Fprintf(&lua_chunk, "%s = %s + %s;", REG_RPC, REG_RPC, args[1])
			case "__RSP":
				fmt.Fprintf(&lua_chunk, "%s = %s + %s;", REG_RSP, REG_RSP, args[1])
			case "__RBP":
				fmt.Fprintf(&lua_chunk, "%s = %s + %s;", REG_RBP, REG_RBP, args[1])
			default:
				fmt.Fprintf(&lua_chunk, "_regs[%s] = _regs[%s] + %s;", args[0], args[0], args[1])
			}

		case "stack_set":
			fmt.Fprintf(&lua_chunk, "_stack[%s + %s] = %s;", REG_RBP, args[0], args[1])

		case "stack_get":
			writeExpr(fmt.Sprintf("_stack[%s + %s]", REG_RBP, args[0]))

		case "stack_push":
			fmt.Fprintf(&lua_chunk, "%s = %s + 1;", REG_RSP, REG_RSP)
			fmt.Fprintf(&lua_chunk, "_stack[%s] = %s;", REG_RSP, args[0])

		case "stack_pop":
			if has_assign {
				fmt.Fprintf(&lua_chunk, "%s = _stack[%s];", assign, REG_RSP)
			}
			fmt.Fprintf(&lua_chunk, "_stack[%s] = nil;", REG_RSP)
			fmt.Fprintf(&lua_chunk, "%s = %s - 1;", REG_RSP, REG_RSP)

		default:
			writeExpr(fmt.Sprintf("%s(%s)", node.Call.Call, strings.Join(args, ",")))
		}

	} else if node.IfStmt != nil {
		fmt.Fprintf(&lua_chunk, "if %s then ", compile_expr(node.IfStmt.Cond))
		for _, b := range node.IfStmt.Body {
			lua_chunk.WriteString(compile_expr(b))
		}
		lua_chunk.WriteString("end;")
	} else if node.Ident != nil {
		return node.Ident.Name
	} else {
		panic("Invalid ast " + fmt.Sprint(node))
	}
	return lua_chunk.String()
}

type AST_Instr struct {
	Name string
	Args []string
	Body []AST_Expr
}

type AST_Expr struct {
	Call   *AST_Expr_Call
	IfStmt *AST_Expr_If
	Ident  *AST_Expr_Ident
}

type AST_Expr_Call struct {
	Assign string
	Call   string
	Args   []AST_Expr
}

type AST_Expr_If struct {
	Cond AST_Expr
	Body []AST_Expr
}

type AST_Expr_Ident struct {
	Name string
}

func parse_parts(p *lib.ParserState[TokenKind]) []AST_Instr {
	res := []AST_Instr{}

	for {
		if !parse_local(p) {
			res = append(res, parse_instr(p))
		}
		if _, err := p.Peek(0); err != nil {
			break
		}
	}

	return res
}

func parse_local(p *lib.ParserState[TokenKind]) bool {
	if _, err := p.ConsumeBody("local"); err == nil {
		if _, err := p.ConsumeBody("function"); err == nil {
			p.PanicKind(lua_parser.NAME)
			p.PanicBody("(")
			parse_def_args(p)
			p.PanicBody(")")
			p.ConsumeBody("return")
			// if _, err := p.ConsumeBody("return"); err == nil {

			// }
			p.PanicBody("end")
		} else {
			p.PanicKind(lua_parser.NAME)
			p.PanicBody("=")
			p.PanicKind(lua_parser.NAME)
		}

		return true
	}
	return false
}

func parse_instr(p *lib.ParserState[TokenKind]) AST_Instr {
	res := AST_Instr{}

	p.PanicBody("function")
	res.Name = p.PanicKind(lua_parser.NAME).Body
	p.PanicBody("(")
	res.Args = parse_def_args(p)
	p.PanicBody(")")
	res.Body = parse_body(p)
	p.PanicBody("end")
	return res
}

func parse_body(p *lib.ParserState[TokenKind]) []AST_Expr {
	res := []AST_Expr{}

	for {
		res = append(res, parse_expr(p))

		if _, err := p.CheckBody("end", 0); err == nil {
			break
		}
	}

	return res
}

func parse_expr(p *lib.ParserState[TokenKind]) AST_Expr {
	res := AST_Expr{}

	if t, err := p.ConsumeKind(lua_parser.NAME); err == nil {
		name := t.Body
		if name == "if" {
			cond := parse_expr(p)
			p.PanicBody("then")
			body := parse_body(p)
			p.PanicBody("end")

			res.IfStmt = &AST_Expr_If{
				Cond: cond,
				Body: body,
			}
		} else if _, err := p.ConsumeBody("("); err == nil {
			args := parse_args(p)
			p.PanicBody(")")

			res.Call = &AST_Expr_Call{
				Assign: "",
				Call:   name,
				Args:   args,
			}
		} else if _, err := p.ConsumeBody("="); err == nil {
			call := p.PanicKind(lua_parser.NAME).Body
			p.PanicBody("(")
			args := parse_args(p)
			p.PanicBody(")")

			res.Call = &AST_Expr_Call{
				Assign: name,
				Call:   call,
				Args:   args,
			}
		} else {
			res.Ident = &AST_Expr_Ident{Name: name}
		}
	} else if t, err := p.ConsumeKind(lua_parser.NAME); err == nil {
		print(t.Body)
	} else {
		panic(err)
	}

	return res
}

func parse_def_args(p *lib.ParserState[TokenKind]) []string {
	res := []string{}
	for {
		if _, err := p.CheckBody(")", 0); err == nil {
			break
		}
		res = append(res, p.PanicKind(lua_parser.NAME).Body)
		if _, err := p.ConsumeBody(","); err != nil {
			break
		}
	}
	return res
}

func parse_args(p *lib.ParserState[TokenKind]) []AST_Expr {
	res := []AST_Expr{}
	for {
		if _, err := p.CheckBody(")", 0); err == nil {
			break
		}
		res = append(res, parse_expr(p))
		if _, err := p.ConsumeBody(","); err != nil {
			break
		}
	}
	return res
}
