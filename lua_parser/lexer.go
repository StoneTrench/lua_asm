package lua_parser

import (
	"sort"
	"strings"

	p "github.com/StoneTrench/lua_asm/parser"
	"github.com/dlclark/regexp2"
)

type TokenKind int

const (
	DISCARD TokenKind = iota
	RESERVED
	NAME

	OPERATOR
	SYMBOL

	STRING_LITERAL
	STRING_DOUBLE
	STRING_SINGLE
	STRING_LONG

	NUMERAL
	FLOAT_HEX
	FLOAT
	INTEGER_HEX
	INTEGER

	BOOLEAN
)

func (t TokenKind) Equals(other any) bool {
	o, egg := other.(TokenKind)
	if !egg {
		return false
	}
	return t == o
}
func (t TokenKind) String() string {
	switch t {
	case DISCARD:
		return "DISCARD"
	case RESERVED:
		return "RESERVED"
	case NAME:
		return "IDENT"

	case OPERATOR:
		return "OPERATOR"
	case SYMBOL:
		return "SYMBOL"

	case STRING_LITERAL:
		return "STRING_LITERAL"
	case STRING_DOUBLE:
		return "STRING_DOUBLE"
	case STRING_SINGLE:
		return "STRING_SINGLE"
	case STRING_LONG:
		return "STRING_LONG"

	case NUMERAL:
		return "NUMERAL"
	case FLOAT_HEX:
		return "FLOAT_HEX"
	case FLOAT:
		return "FLOAT"
	case INTEGER_HEX:
		return "INTEGER_HEX"
	case INTEGER:
		return "INTEGER"

	case BOOLEAN:
		return "BOOLEAN"
	}
	return "UNKNOWN"
}

func regexFromWords(items []string) string {
	sort.Slice(items, func(a, b int) bool { return len(items[a]) > len(items[b]) })
	return `\b(` + strings.Join(items, `|`) + `)\b`
}
func regexFromSymbols(items []string) string {
	sort.Slice(items, func(a, b int) bool { return len(items[a]) > len(items[b]) })
	for i, v := range items {
		items[i] = regexp2.Escape(v)
	}
	return `(` + strings.Join(items, `)|(`) + `)`
}

var arr_RESERVED = []string{
	"and", "break", "do", "else", "elseif", "end",
	"false", "for", "function", "global", "goto", "if",
	"in", "local", "nil", "not", "or", "repeat",
	"return", "then", "true", "until", "while",
}

func getOpPrecedence(body string) (prec int, rightAssoc bool, ok bool) {
	switch body {
	case "or":
		return 1, false, true
	case "and":
		return 2, false, true
	case "<", ">", "<=", ">=", "~=", "==":
		return 3, false, true
	case "|":
		return 4, false, true
	case "~":
		return 5, false, true
	case "&":
		return 6, false, true
	case "<<", ">>":
		return 7, false, true
	case "..":
		return 8, true, true
	case "+", "-":
		return 9, false, true
	case "*", "/", "//", "%":
		return 10, false, true
	case "^":
		return 11, true, true
	}
	return 0, false, false
}

var regex_NAME = `[_a-zA-Z][_a-zA-Z0-9]*`
var arr_OPERATOR = []string{
	"+", "-", "*", "/", "%", "^", "#",
	"&", "~", "|", "<<", ">>", "//",
	"==", "~=", "<=", ">=", "<", ">", "=",
}
var arr_SYMBOL = []string{
	"(", ")", "{", "}", "[", "]", "::",
	";", ":", ",", ".", "..", "...",
}

var regex_STRING_DOUBLE = `"([^"\\]|\\(?:[abfnrtv\\"']|\r?\n|\z\s*|x[0-9a-fA-F]{2}|[0-9]{1,3}|u\{[0-9a-fA-F]+\}))*"`
var regex_STRING_SINGLE = `'([^'\\]|\\(?:[abfnrtv\\"']|\r?\n|\z\s*|x[0-9a-fA-F]{2}|[0-9]{1,3}|u\{[0-9a-fA-F]+\}))*'`
var regex_STRING_LONG = `\[(=*)\[.*?\]\1\]`

var regex_FLOAT_HEX = `0[xX][0-9a-fA-F]+(\.[0-9a-fA-F]+)|([pP]?[+-][0-9a-fA-F]+)`
var regex_FLOAT = `[0-9]+(\.[0-9]+)|([eE]?[+-][0-9]+)`
var regex_INTEGER_HEX = `0[xX][0-9a-fA-F]+`
var regex_INTEGER = `[0-9]+`

var regex_COMMENT = `(--[^\r\n]*)|(--\[(=*)\[.*?\]\1\])`

var lexerConfig = p.LexerOptions[TokenKind]{
	Kinds: []p.LexerKind[TokenKind]{
		{
			Regex: `\s`,
			Kind:  DISCARD,
			Skip:  true,
		},
		{
			Regex: regex_COMMENT,
			Kind:  DISCARD,
			Skip:  true,
		},
		{
			Regex: regexFromWords(arr_RESERVED),
			Kind:  RESERVED,
			Skip:  false,
		},
		{
			Regex: regex_NAME,
			Kind:  NAME,
			Skip:  false,
		},
		{
			Regex: regexFromSymbols(arr_OPERATOR),
			Kind:  OPERATOR,
			Skip:  false,
		},
		{
			Regex: regexFromSymbols(arr_SYMBOL),
			Kind:  SYMBOL,
			Skip:  false,
		},
		{
			Regex: regex_STRING_DOUBLE,
			Kind:  STRING_DOUBLE,
			Skip:  false,
		},
		{
			Regex: regex_STRING_SINGLE,
			Kind:  STRING_SINGLE,
			Skip:  false,
		},
		{
			Regex: regex_STRING_LONG,
			Kind:  STRING_LONG,
			Skip:  false,
		},
		{
			Regex: regex_FLOAT_HEX,
			Kind:  FLOAT_HEX,
			Skip:  false,
		},
		{
			Regex: regex_FLOAT,
			Kind:  FLOAT,
			Skip:  false,
		},
		{
			Regex: regex_INTEGER_HEX,
			Kind:  INTEGER_HEX,
			Skip:  false,
		},
		{
			Regex: regex_INTEGER,
			Kind:  INTEGER,
			Skip:  false,
		},
	},
}

func LuaLexer(chunk string) ([]p.Token[TokenKind], error) {
	res, err := p.Lexer(chunk, &lexerConfig)
	return res, err
}
