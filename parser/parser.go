package parser

import "fmt"

type Parser struct {
	Pos    int
	Tokens []Token
}

func (p *Parser) Peek() (Token, error) {
	if p.Pos < len(p.Tokens) {
		return p.Tokens[p.Pos], nil
	}
	return Token{}, fmt.Errorf("ran out of tokens, unexpected <eof>, at %d", p.Pos)
}

func (p *Parser) CheckKind(kind int) (Token, error) {
	t, err := p.Peek()
	if err != nil {
		return Token{}, err
	}

	if t.Kind != kind {
		return Token{}, fmt.Errorf("expected kind %d, got (%d '%s'), at %d", kind, t.Kind, t.Body, t.Offset)
	}

	return t, nil
}
func (p *Parser) CheckBody(body string) (Token, error) {
	t, err := p.Peek()
	if err != nil {
		return Token{}, err
	}

	if t.Body != body {
		return Token{}, fmt.Errorf("expected body '%s', got (%d '%s'), at %d", body, t.Kind, t.Body, t.Offset)
	}

	return t, nil
}
func (p *Parser) Check(kind int, body string) (Token, error) {
	_, err := p.CheckKind(kind)
	if err != nil {
		return Token{}, err
	}
	t, err := p.CheckBody(body)
	if err != nil {
		return Token{}, err
	}
	return t, nil
}

func (p *Parser) ConsumeKind(kind int) (Token, error) {
	t, err := p.CheckKind(kind)
	if err != nil {
		return Token{}, err
	}
	p.Pos++
	return t, nil
}
func (p *Parser) ConsumeBody(body string) (Token, error) {
	t, err := p.CheckBody(body)
	if err != nil {
		return Token{}, err
	}
	p.Pos++
	return t, nil
}
func (p *Parser) Consume() (Token, error) {
	t, err := p.Peek()
	if err != nil {
		return Token{}, err
	}
	p.Pos++
	return t, nil
}

func (p *Parser) AssertKind(kind int) Token {
	t, err := p.ConsumeKind(kind)
	if err != nil {
		panic(err)
	}
	return t
}
func (p *Parser) AssertBody(body string) Token {
	t, err := p.ConsumeBody(body)
	if err != nil {
		panic(err)
	}
	return t
}
func (p *Parser) Assert(kind int, body string) Token {
	_, err := p.ConsumeKind(kind)
	if err != nil {
		panic(err)
	}
	t, err := p.ConsumeBody(body)
	if err != nil {
		panic(err)
	}
	return t
}
