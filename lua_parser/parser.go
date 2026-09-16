package lua_parser

import (
	. "github.com/StoneTrench/lua_asm/lua_parser/ast"
	"github.com/StoneTrench/lua_asm/parser"
)

// var indent = 0
// func debug_printf(format string, a ...any) {
// 	fmt.Print(strings.Repeat("| ", indent))
// 	fmt.Printf(format, a...)
// }

type LuaParserState = parser.ParserState[TokenKind]
type Token = parser.Token[TokenKind]

func CreateString(n string, s parser.Span) *ExpString {
	return &ExpString{
		Span:  s,
		Kind:  STRING_LITERAL.String(),
		Value: n,
	}
}

var BinopToMetamethod = map[string]string{
	"+":  "__add",
	"-":  "__sub",
	"*":  "__mul",
	"/":  "__div",
	"%":  "__mod",
	"^":  "__pow",
	"//": "__idiv",

	"&":  "__band",
	"|":  "__bor",
	"~":  "__bxor",
	"<<": "__shl",
	">>": "__shr",

	"==": "__eq",
	"<":  "__lt",
	"<=": "__le",
	">":  "__gt",
	">=": "__ge",

	"..": "__concat",
}

func LuaBuildAST(tokens []Token) (*NodeBlock, error) {
	p := LuaParserState{
		Index:  0,
		Tokens: tokens,
	}

	// for _, v := range tokens {
	// 	fmt.Printf("%s % 10s %s\n", v.Span.String(), v.Kind.String(), v.Body)
	// }

	return ast_nodeChunk(&p)
}

func ast_nodeChunk(p *LuaParserState) (*NodeBlock, error) {
	blk, err := ast_nodeBlock(p, "")
	if err != nil {
		return nil, err
	}

	return blk, nil
}
func ast_nodeBlock(p *LuaParserState, stop_token string) (*NodeBlock, error) {
	res := NodeBlock{
		Span:  p.GetSpan(),
		Stats: []IStat{},
	}

	for p.Index < len(p.Tokens) {
		if p.ConsumeBool(RESERVED, stop_token) {
			break
		}
		s, err := ast_stat(p)
		if err != nil {
			return nil, err
		}
		res.Stats = append(res.Stats, s)
	}

	res.Span = res.Span.Envelop(p.GetSpan())
	return &res, nil
}
func ast_stat(p *LuaParserState) (IStat, error) {
	spn := p.GetSpan()

	if p.ConsumeBool(SYMBOL, ";") {
		return &StatNop{
			Span: spn.Envelop(p.GetSpan()),
		}, nil
	}
	if p.ConsumeBool(SYMBOL, "::") {
		v, err := p.ConsumeKind(NAME)
		if err != nil {
			return nil, err
		}
		_, err = p.Consume(SYMBOL, "::")
		if err != nil {
			return nil, err
		}
		return &StatLabel{
			Span: spn.Envelop(p.GetSpan()),
			Name: v.Body,
		}, nil
	}
	if p.ConsumeBool(RESERVED, "break") {
		return &StatBreak{
			Span: spn.Envelop(p.GetSpan()),
		}, nil
	}
	if p.ConsumeBool(RESERVED, "goto") {
		name, err := p.ConsumeKind(NAME)
		if err != nil {
			return nil, err
		}
		return &StatGoto{
			Span: spn.Envelop(p.GetSpan()),
			Name: name.Body,
		}, nil
	}
	if p.ConsumeBool(RESERVED, "do") {
		blk, err := ast_nodeBlock(p, "end")
		if err != nil {
			return nil, err
		}
		return &StatDo{
			Span:  spn.Envelop(p.GetSpan()),
			Block: blk,
		}, nil
	}
	if p.ConsumeBool(RESERVED, "while") {
		exp, err := ast_exp(p)
		if err != nil {
			return nil, err
		}
		_, err = p.Consume(RESERVED, "do")
		if err != nil {
			return nil, err
		}
		blk, err := ast_nodeBlock(p, "end")
		if err != nil {
			return nil, err
		}
		return &StatWhile{
			Span:  spn.Envelop(p.GetSpan()),
			Cond:  exp,
			Block: blk,
		}, nil
	}
	if p.ConsumeBool(RESERVED, "repeat") {
		blk, err := ast_nodeBlock(p, "until")
		if err != nil {
			return nil, err
		}
		exp, err := ast_exp(p)
		if err != nil {
			return nil, err
		}

		return &StatRepeat{
			Span:  spn.Envelop(p.GetSpan()),
			Cond:  exp,
			Block: blk,
		}, nil
	}
	if p.ConsumeBool(RESERVED, "if") {
		cond, err := ast_exp(p)
		if err != nil {
			return nil, err
		}
		_, err = p.Consume(RESERVED, "then")
		if err != nil {
			return nil, err
		}
		ifs := []StatIfSub{}
		stats := []IStat{}
		var otherwise *NodeBlock

		for {
			if p.CheckBool(RESERVED, "else", 0) {
				break
			}
			if p.CheckBool(RESERVED, "elseif", 0) {
				break
			}
			if p.CheckBool(RESERVED, "end", 0) {
				break
			}
			s, err := ast_stat(p)
			if err != nil {
				return nil, err
			}
			stats = append(stats, s)
		}

		for {
			if p.ConsumeBool(RESERVED, "end") {
				break
			} else if p.ConsumeBool(RESERVED, "else") {
				ifs = append(ifs, StatIfSub{
					Cond: cond,
					Block: &NodeBlock{
						Span: parser.CombineSpans(stats),
					},
				})

				blk, err := ast_nodeBlock(p, "end")
				if err != nil {
					return nil, err
				}
				otherwise = blk
				break
			} else if p.ConsumeBool(RESERVED, "elseif") {
				ifs = append(ifs, StatIfSub{
					Cond: cond,
					Block: &NodeBlock{
						Span: parser.CombineSpans(stats),
					},
				})
				stats = []IStat{}

				cond, err = ast_exp(p)
				if err != nil {
					return nil, err
				}
				_, err = p.Consume(RESERVED, "then")
				if err != nil {
					return nil, err
				}

				for {
					if p.CheckBool(RESERVED, "else", 0) {
						break
					}
					if p.CheckBool(RESERVED, "elseif", 0) {
						break
					}
					if p.CheckBool(RESERVED, "end", 0) {
						break
					}
					s, err := ast_stat(p)
					if err != nil {
						return nil, err
					}
					stats = append(stats, s)
				}
			} else {
				return nil, err
			}
		}

		return &StatIf{
			Span: spn.Envelop(p.GetSpan()),
			If:   ifs,
			Else: otherwise,
		}, nil
	}
	if p.ConsumeBool(RESERVED, "for") {
		if p.CheckBool(OPERATOR, "=", 1) {
			name, err := p.ConsumeKind(NAME)
			if err != nil {
				return nil, err
			}
			_, err = p.Consume(OPERATOR, "=")
			if err != nil {
				return nil, err
			}
			exp1, err := ast_exp(p)
			if err != nil {
				return nil, err
			}
			_, err = p.Consume(SYMBOL, ",")
			if err != nil {
				return nil, err
			}
			exp2, err := ast_exp(p)
			if err != nil {
				return nil, err
			}
			var exp3 IExp
			if p.ConsumeBool(SYMBOL, ",") {
				exp3, err = ast_exp(p)
				if err != nil {
					return nil, err
				}
			}
			_, err = p.Consume(RESERVED, "do")
			if err != nil {
				return nil, err
			}
			blk, err := ast_nodeBlock(p, "end")
			if err != nil {
				return nil, err
			}

			return &StatFori{
				Span:  spn.Envelop(p.GetSpan()),
				Name:  name.Body,
				Exp1:  exp1,
				Exp2:  exp2,
				Exp3:  exp3,
				Block: blk,
			}, nil
		} else {
			namelist, err := ast_namelist(p, ",")
			if err != nil {
				return nil, err
			}
			_, err = p.Consume(RESERVED, "in")
			if err != nil {
				return nil, err
			}
			explist, err := ast_explist(p)
			if err != nil {
				return nil, err
			}
			_, err = p.Consume(RESERVED, "do")
			if err != nil {
				return nil, err
			}
			blk, err := ast_nodeBlock(p, "end")
			if err != nil {
				return nil, err
			}

			return &StatForiter{
				Span:  spn.Envelop(p.GetSpan()),
				Name:  namelist,
				Exp:   explist,
				Block: blk,
			}, nil
		}
	}
	if p.ConsumeBool(RESERVED, "function") {
		name, err := ast_namelist(p, ".")
		if err != nil {
			return nil, err
		}
		has_colon := false
		if p.ConsumeBool(SYMBOL, ":") {
			v, err := p.ConsumeKind(NAME)
			if err != nil {
				return nil, err
			}
			name = append(name, v.Body)
			has_colon = true
		}

		body, err := ast_expFunctionDef(p)
		if err != nil {
			return nil, err
		}

		return &StatFuncdef{
			Span:     spn.Envelop(p.GetSpan()),
			Local:    false,
			Name:     name,
			HasColon: has_colon,
			Body:     body,
		}, nil
	}
	if p.CheckBool(RESERVED, "local", 0) && p.CheckBool(RESERVED, "function", 1) {
		p.Panic(RESERVED, "local")
		p.Panic(RESERVED, "function")

		name, err := p.ConsumeKind(NAME)
		if err != nil {
			return nil, err
		}

		body, err := ast_expFunctionDef(p)
		if err != nil {
			return nil, err
		}

		return &StatFuncdef{
			Span:     spn.Envelop(p.GetSpan()),
			Local:    true,
			Name:     []string{name.Body},
			HasColon: false,
			Body:     body,
		}, nil
	}
	if p.CheckBool(RESERVED, "global", 0) && p.CheckBool(RESERVED, "function", 1) {
		p.Panic(RESERVED, "global")
		p.Panic(RESERVED, "function")

		name, err := p.ConsumeKind(NAME)
		if err != nil {
			return nil, err
		}

		body, err := ast_expFunctionDef(p)
		if err != nil {
			return nil, err
		}

		return &StatFuncdef{
			Span:     spn.Envelop(p.GetSpan()),
			Local:    false,
			Name:     []string{name.Body},
			HasColon: false,
			Body:     body,
		}, nil
	}
	if p.ConsumeBool(RESERVED, "local") {
		names, err := ast_namelist(p, ",")
		if err != nil {
			return nil, err
		}

		var exprs []IExp

		if p.ConsumeBool(OPERATOR, "=") {
			exprs, err = ast_explist(p)
			if err != nil {
				return nil, err
			}
		}

		return &StatDeclare{
			Span:  spn.Envelop(p.GetSpan()),
			Local: true,
			Name:  names,
			Exp:   exprs,
		}, nil
	}
	if p.ConsumeBool(RESERVED, "global") {
		names, err := ast_namelist(p, ",")
		if err != nil {
			return nil, err
		}

		var exprs []IExp

		if p.ConsumeBool(OPERATOR, "=") {
			exprs, err = ast_explist(p)
			if err != nil {
				return nil, err
			}
		}

		return &StatDeclare{
			Span:  spn.Envelop(p.GetSpan()),
			Local: false,
			Name:  names,
			Exp:   exprs,
		}, nil
	}
	if p.ConsumeBool(RESERVED, "return") {
		explist, _ := ast_explist(p)
		p.Consume(SYMBOL, ";")
		return &StatRet{
			Span: spn.Envelop(p.GetSpan()),
			Exp:  explist,
		}, nil
	}

	// TODO: Function call, assignment
	post, err := ast_exp_postfix(p)
	if err != nil {
		return nil, err
	}

	if p.CheckBool(SYMBOL, ",", 0) || p.CheckBool(OPERATOR, "=", 0) {
		varr, ok := post.(IVarr)
		if !ok {
			return nil, p.GetError("expected var expression")
		}
		variables := []IVarr{varr}

		for p.ConsumeBool(SYMBOL, ",") {
			nextVar, err := ast_exp_postfix(p)
			if err != nil {
				return nil, err
			}
			varr, ok := nextVar.(IVarr)
			if !ok {
				return nil, p.GetError("expected var expression")
			}
			variables = append(variables, varr)
		}

		_, err = p.Consume(OPERATOR, "=")
		if err != nil {
			return nil, err
		}

		explist, err := ast_explist(p)
		if err != nil {
			return nil, err
		}

		return &StatAssign{
			Span: post.GetSpan().Envelop(p.GetSpan()),
			Varr: variables,
			Exp:  explist,
		}, nil
	} else {
		s, ok := post.(IStat)
		if !ok {
			return nil, p.GetError("expected function or method call")
		}

		return s, nil
	}

	// return nil, p.GetError("failed to parse statement")
}

func ast_namelist(p *LuaParserState, separator string) ([]string, error) {
	list := []string{}

	for {
		v, err := p.ConsumeKind(NAME)
		if err != nil {
			return nil, err
		}
		list = append(list, v.Body)
		if !p.ConsumeBool(SYMBOL, separator) {
			break
		}
	}

	return list, nil
}
func ast_explist(p *LuaParserState) ([]IExp, error) {
	list := []IExp{}

	for {
		v, err := ast_exp(p)
		if err != nil {
			return nil, err
		}
		list = append(list, v)
		if !p.ConsumeBool(SYMBOL, ",") {
			break
		}
	}

	return list, nil
}
func ast_args(p *LuaParserState) ([]IExp, error) {
	if p.ConsumeBool(SYMBOL, "(") {
		if p.ConsumeBool(SYMBOL, ")") {
			return nil, nil
		}

		explist, err := ast_explist(p)
		if err != nil {
			return nil, err
		}
		_, err = p.Consume(SYMBOL, ")")
		if err != nil {
			return nil, err
		}

		return explist, nil
	}

	if res, err := ast_expStringLiteral(p); err == nil {
		return []IExp{res}, nil
	}
	if res, err := ast_expTableConstructor(p); err == nil {
		return []IExp{res}, nil
	}

	return nil, p.GetError("failed to parse function arguments")
}

func ast_expFunctionDef(p *LuaParserState) (*ExpFunctionDef, error) {
	res := ExpFunctionDef{
		Span: p.GetSpan(),
	}

	_, err := p.Consume(SYMBOL, "(")
	if err != nil {
		return nil, err
	}

	for {
		if p.CheckBool(SYMBOL, ")", 0) {
			break
		}

		if p.ConsumeBool(SYMBOL, "...") {
			res.HasVararg = true
			v, err := p.ConsumeKind(NAME)
			if err == nil {
				res.VarargName = v.Body
			}
			break
		}

		v, err := p.ConsumeKind(NAME)
		if err != nil {
			return nil, err
		}
		res.Params = append(res.Params, v.Body)
		if !p.ConsumeBool(SYMBOL, ",") {
			break
		}
	}

	_, err = p.Consume(SYMBOL, ")")
	if err != nil {
		return nil, err
	}

	res.Block, err = ast_nodeBlock(p, "end")
	if err != nil {
		return nil, err
	}

	res.Span = res.Span.Envelop(p.GetSpan())
	return &res, nil
}
func ast_expTableConstructor(p *LuaParserState) (*ExpTableConstructor, error) {
	spn := p.GetSpan()
	_, err := p.Consume(SYMBOL, "{")
	if err != nil {
		return nil, err
	}

	tbl_arr := []IExp{}
	tbl_map := [][2]IExp{}
	tbl_name := []struct {
		Key string
		Exp IExp
	}{}

	for {
		if p.CheckBool(SYMBOL, "}", 0) {
			break
		}

		if p.ConsumeBool(SYMBOL, "[") {
			idx, err := ast_exp(p)
			if err != nil {
				return nil, err
			}
			_, err = p.Consume(SYMBOL, "]")
			if err != nil {
				return nil, err
			}
			_, err = p.Consume(OPERATOR, "=")
			if err != nil {
				return nil, err
			}
			exp, err := ast_exp(p)
			if err != nil {
				return nil, err
			}
			tbl_map = append(tbl_map, [2]IExp{idx, exp})
		} else if p.CheckKindBool(NAME, 0) && p.CheckBool(OPERATOR, "=", 1) {
			nameTok, _ := p.ConsumeKind(NAME)
			_, _ = p.Consume(OPERATOR, "=")

			exp, err := ast_exp(p)
			if err != nil {
				return nil, err
			}
			tbl_name = append(tbl_name, struct {
				Key string
				Exp IExp
			}{
				Key: nameTok.Body,
				Exp: exp,
			})
		} else {
			valExp, err := ast_exp(p)
			if err != nil {
				return nil, err
			}
			tbl_arr = append(tbl_arr, valExp)

		}

		if p.CheckBool(SYMBOL, ",", 0) || p.CheckBool(SYMBOL, ";", 0) {
			p.ConsumeNone()
		} else {
			if !p.CheckBool(SYMBOL, "}", 0) {
				return nil, p.GetError("expected ',' or ';' or '}'")
			}
		}
	}

	_, err = p.Consume(SYMBOL, "}")
	if err != nil {
		return nil, err
	}

	return &ExpTableConstructor{
		Span:        spn.Envelop(p.GetSpan()),
		NameFields:  tbl_name,
		MapFields:   tbl_map,
		ArrayFields: tbl_arr,
	}, nil
}
func ast_expBool(p *LuaParserState) (*ExpBool, error) {
	if p.ConsumeBool(RESERVED, "false") {
		return &ExpBool{
			Span:  p.GetSpan(),
			Value: false,
		}, nil
	}
	if p.ConsumeBool(RESERVED, "true") {
		return &ExpBool{
			Span:  p.GetSpan(),
			Value: true,
		}, nil
	}

	_, err := p.Check(BOOLEAN, "", 0)
	return nil, err
}
func ast_expNumeral(p *LuaParserState) (*ExpNumeral, error) {
	if t, err := p.ConsumeKind(FLOAT_HEX); err == nil {
		return &ExpNumeral{
			Span:  p.GetSpan(),
			Kind:  t.Kind.String(),
			Value: t.Body,
		}, nil
	}
	if t, err := p.ConsumeKind(FLOAT); err == nil {
		return &ExpNumeral{
			Span:  p.GetSpan(),
			Kind:  t.Kind.String(),
			Value: t.Body,
		}, nil
	}
	if t, err := p.ConsumeKind(INTEGER_HEX); err == nil {
		return &ExpNumeral{
			Span:  p.GetSpan(),
			Kind:  t.Kind.String(),
			Value: t.Body,
		}, nil
	}
	if t, err := p.ConsumeKind(INTEGER); err == nil {
		return &ExpNumeral{
			Span:  p.GetSpan(),
			Kind:  t.Kind.String(),
			Value: t.Body,
		}, nil
	}

	_, err := p.Check(NUMERAL, "", 0)
	return nil, err
}
func ast_expStringLiteral(p *LuaParserState) (*ExpString, error) {
	if t, err := p.ConsumeKind(STRING_DOUBLE); err == nil {
		return &ExpString{
			Span:  p.GetSpan(),
			Kind:  t.Kind.String(),
			Value: t.Body,
		}, nil
	}
	if t, err := p.ConsumeKind(STRING_SINGLE); err == nil {
		return &ExpString{
			Span:  p.GetSpan(),
			Kind:  t.Kind.String(),
			Value: t.Body,
		}, nil
	}
	if t, err := p.ConsumeKind(STRING_LONG); err == nil {
		return &ExpString{
			Span:  p.GetSpan(),
			Kind:  t.Kind.String(),
			Value: t.Body,
		}, nil
	}

	_, err := p.Check(STRING_LITERAL, "", 0)
	return nil, err
}
func ast_expName(p *LuaParserState) (*ExpName, error) {
	res, err := p.ConsumeKind(NAME)
	if err != nil {
		return nil, err
	}
	return &ExpName{
		Span: res.Span,
		Name: res.Body,
	}, nil
}

func ast_exp_operand(p *LuaParserState) (IExp, error) {
	span := p.GetSpan()

	if p.ConsumeBool(RESERVED, "nil") {
		return &ExpNil{
			Span: span.Envelop(p.GetSpan()),
		}, nil
	}
	if res, err := ast_expBool(p); err == nil {
		return res, nil
	}

	if res, err := ast_expNumeral(p); err == nil {
		return res, nil
	}
	if res, err := ast_expStringLiteral(p); err == nil {
		return res, nil
	}
	if p.ConsumeBool(RESERVED, "...") {
		return &ExpVararg{
			Span: span.Envelop(p.GetSpan()),
		}, nil
	}
	if p.ConsumeBool(RESERVED, "function") {
		return ast_expFunctionDef(p)
	}
	if res, err := ast_expTableConstructor(p); err == nil {
		return res, nil
	}
	if res, err := ast_expName(p); err == nil {
		return res, nil
	}
	if p.ConsumeBool(SYMBOL, "(") {
		res, err := ast_exp(p)
		if err != nil {
			return nil, err
		}
		_, err = p.Consume(SYMBOL, ")")
		if err != nil {
			return nil, err
		}
		return res, nil
	}

	return nil, p.GetError("failed to parse operand")
}
func ast_exp_postfix(p *LuaParserState) (IExp, error) {
	span := p.GetSpan()

	curr, err := ast_exp_operand(p)
	if err != nil {
		return nil, err
	}

	for {
		if p.ConsumeBool(SYMBOL, "[") {
			index, err := ast_exp(p)
			if err != nil {
				return nil, err
			}
			_, err = p.Consume(SYMBOL, "]")
			if err != nil {
				return nil, err
			}

			curr = &ExpMethodCall{
				Span:       span.Envelop(p.GetSpan()),
				IsOperator: true,
				Prefix:     curr,
				Name:       "__index",
				Args:       []IExp{index},
			}
		} else if p.ConsumeBool(SYMBOL, ".") {
			index, err := p.ConsumeKind(NAME)
			if err != nil {
				return nil, err
			}

			curr = &ExpMethodCall{
				Span:       span.Envelop(p.GetSpan()),
				IsOperator: true,
				Prefix:     curr,
				Name:       "__index",
				Args:       []IExp{CreateString(index.Body, index.Span)},
			}
		} else if p.ConsumeBool(SYMBOL, ":") {
			name, err := p.ConsumeKind(NAME)
			if err != nil {
				return nil, err
			}
			args, err := ast_args(p)
			if err != nil {
				return nil, err
			}

			curr = &ExpMethodCall{
				Span:       span.Envelop(p.GetSpan()),
				IsOperator: false,
				Prefix:     curr,
				Name:       name.Body,
				Args:       args,
			}
		} else if p.CheckBool(SYMBOL, "(", 0) {
			args, err := ast_args(p)
			if err != nil {
				return nil, err
			}

			curr = &ExpFunctionCall{
				Span:       span.Envelop(p.GetSpan()),
				IsOperator: false,
				Prefix:     curr,
				Args:       args,
			}
		} else {
			break
		}
	}

	return curr, nil
}
func ast_exp_prefix(p *LuaParserState) (IExp, error) {
	span := p.GetSpan()

	if p.ConsumeBool(OPERATOR, "-") {
		exp, err := ast_exp_postfix(p)
		if err != nil {
			return nil, err
		}

		return &ExpMethodCall{
			Span:       span.Envelop(p.GetSpan()),
			IsOperator: true,
			Prefix:     exp,
			Name:       "__unm",
			Args:       []IExp{},
		}, nil
	}
	if p.ConsumeBool(RESERVED, "not") || p.ConsumeBool(RESERVED, "~") {
		exp, err := ast_exp_postfix(p)
		if err != nil {
			return nil, err
		}

		return &ExpMethodCall{
			Span:       span.Envelop(p.GetSpan()),
			IsOperator: true,
			Prefix:     exp,
			Name:       "__bnot",
			Args:       []IExp{},
		}, nil
	}
	if p.ConsumeBool(OPERATOR, "#") {
		exp, err := ast_exp_postfix(p)
		if err != nil {
			return nil, err
		}

		return &ExpMethodCall{
			Span:       span.Envelop(p.GetSpan()),
			IsOperator: true,
			Prefix:     exp,
			Name:       "__len",
			Args:       []IExp{},
		}, nil
	}

	return ast_exp_postfix(p)
}
func ast_exp_binop(p *LuaParserState, precedence int) (IExp, error) {
	span := p.GetSpan()

	left, err := ast_exp_prefix(p)
	if err != nil {
		return nil, err
	}

	for {
		nextTok, err := p.Peek(0)
		if err != nil {
			break
		}

		opPrec, rightAssoc, isBinOp := getOpPrecedence(nextTok.Body)

		if !isBinOp || opPrec < precedence {
			break
		}

		// if opPrec == precedence && !rightAssoc {
		// 	break
		// }

		opToken, err := p.ConsumeNone()
		if err != nil {
			return nil, err
		}

		nextMinPrecedence := opPrec
		if !rightAssoc {
			nextMinPrecedence++
		}

		right, err := ast_exp_binop(p, nextMinPrecedence)
		if err != nil {
			return nil, err
		}

		method, exists := BinopToMetamethod[opToken.Body]
		if !exists {
			return nil, p.GetError("no such operand exists")
		}

		left = &ExpMethodCall{
			Span:       span.Envelop(p.GetSpan()),
			Prefix:     left,
			IsOperator: true,
			Name:       method,
			Args:       []IExp{right},
		}
	}

	return left, nil
}
func ast_exp(p *LuaParserState) (IExp, error) {
	return ast_exp_binop(p, 1)
}
