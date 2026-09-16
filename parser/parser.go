package parser

import (
	"fmt"
	"runtime/debug"
)

type ParserState[T ITokenKind] struct {
	Index  int
	Tokens []Token[T]
}

func (p *ParserState[T]) HasTokens() bool {
	return p.Index < len(p.Tokens)
}

func (p *ParserState[T]) GetErrorToken(message string, token Token[T]) error {
	return fmt.Errorf(
		"%s, got (%s '%s') at %s\n\nStack trace:\n%s",
		message,
		token.Kind.String(),
		token.Body,
		token.Span.String(),
		debug.Stack(),
	)
}

func (p *ParserState[T]) GetError(message string) error {
	return p.GetErrorToken(message, p.Tokens[p.GetPos()])
}

func (p *ParserState[T]) GetPos() int {
	if p.Index < len(p.Tokens) {
		return p.Index
	}
	return len(p.Tokens) - 1
}

func (p *ParserState[T]) GetSpan() Span {
	return p.Tokens[p.GetPos()].Span
}

func (p *ParserState[T]) Peek(offset int) (Token[T], error) {
	if (p.Index + offset) < 0 {
		return Token[T]{}, p.GetError("index outside the bounds of the tokens (i < 0)")
	}
	if (p.Index + offset) < len(p.Tokens) {
		t := p.Tokens[p.Index+offset]
		return t, nil
	}
	if len(p.Tokens) == 0 {
		return Token[T]{}, p.GetError("zero tokens in the parser")
	}
	return Token[T]{}, p.GetErrorToken("ran out of Tokens, unexpected <eof>", p.Tokens[len(p.Tokens)-1])
}

func (p *ParserState[T]) CheckKind(kind T, offst int) (Token[T], error) {
	t, err := p.Peek(offst)
	if err != nil {
		return Token[T]{}, err
	}

	if !t.Kind.Equals(kind) {
		return Token[T]{}, p.GetErrorToken(fmt.Sprintf("expected kind %s", kind.String()), t)
	}

	return t, nil
}
func (p *ParserState[T]) CheckBody(body string, offst int) (Token[T], error) {
	t, err := p.Peek(offst)
	if err != nil {
		return Token[T]{}, err
	}

	if t.Body != body {
		return Token[T]{}, p.GetErrorToken(fmt.Sprintf("expected body '%s'", body), t)
	}

	return t, nil
}
func (p *ParserState[T]) Check(kind T, body string, offst int) (Token[T], error) {
	_, err := p.CheckKind(kind, offst)
	if err != nil {
		return Token[T]{}, err
	}
	t, err := p.CheckBody(body, offst)
	if err != nil {
		return Token[T]{}, err
	}
	return t, nil
}
func (p *ParserState[T]) CheckBool(kind T, body string, offst int) bool {
	_, err := p.Check(kind, body, offst)
	return err == nil
}
func (p *ParserState[T]) CheckKindBool(kind T, offst int) bool {
	_, err := p.CheckKind(kind, offst)
	return err == nil
}

func (p *ParserState[T]) Consume(kind T, body string) (Token[T], error) {
	t, err := p.Check(kind, body, 0)
	if err != nil {
		return Token[T]{}, err
	}
	p.Index++
	return t, nil
}
func (p *ParserState[T]) ConsumeKind(kind T) (Token[T], error) {
	t, err := p.CheckKind(kind, 0)
	if err != nil {
		return Token[T]{}, err
	}
	p.Index++
	return t, nil
}
func (p *ParserState[T]) ConsumeBody(body string) (Token[T], error) {
	t, err := p.CheckBody(body, 0)
	if err != nil {
		return Token[T]{}, err
	}
	p.Index++
	return t, nil
}
func (p *ParserState[T]) ConsumeNone() (Token[T], error) {
	t, err := p.Peek(0)
	if err != nil {
		return Token[T]{}, err
	}
	p.Index++
	return t, nil
}
func (p *ParserState[T]) ConsumeBool(kind T, body string) bool {
	_, err := p.Consume(kind, body)
	return err == nil
}

func (p *ParserState[T]) PanicKind(kind T) Token[T] {
	t, err := p.ConsumeKind(kind)
	if err != nil {
		panic(err)
	}
	return t
}
func (p *ParserState[T]) PanicBody(body string) Token[T] {
	t, err := p.ConsumeBody(body)
	if err != nil {
		panic(err)
	}
	return t
}
func (p *ParserState[T]) Panic(kind T, body string) Token[T] {
	_, err := p.CheckKind(kind, 0)
	if err != nil {
		panic(err)
	}
	t, err := p.ConsumeBody(body)
	if err != nil {
		panic(err)
	}
	return t
}
