package parser

import (
	"fmt"
	"sort"
	"strings"

	"github.com/dlclark/regexp2"
)

type ITokenKind interface {
	Equals(other any) bool
	String() string
}

type Token[T ITokenKind] struct {
	Body string
	Kind T
	Span Span
}

type LexerKind[T ITokenKind] struct {
	Regex string
	Kind  T
	Skip  bool
}

type LexerOptions[T ITokenKind] struct {
	Kinds     []LexerKind[T]
	DoNotSkip bool
}

func Lexer[T ITokenKind](chunk string, config *LexerOptions[T]) ([]Token[T], error) {

	compiledExpressions := make([]*regexp2.Regexp, len(config.Kinds))
	for i, v := range config.Kinds {
		exprStr := "(?s)^" + v.Regex
		expr, err := regexp2.Compile(exprStr, 0)
		if err != nil {
			return nil, fmt.Errorf("regex compilation error on rule %d (%s): %w", i, v.Kind.String(), err)
		}
		compiledExpressions[i] = expr
	}

	tokens := []Token[T]{}
	line := 1
	offset := 0
	runes := []rune(chunk)

	for offset < len(runes) {
		remaining := string(runes[offset:])

		var longestMatch string
		var matchedKindIdx = -1

		for i, expr := range compiledExpressions {
			m, err := expr.FindStringMatch(remaining)
			if err != nil {
				return nil, fmt.Errorf("lexical execution error at offset %d: %w", offset, err)
			}

			if m != nil && m.Index == 0 {
				longestMatch = m.String()
				matchedKindIdx = i
				break
			}
		}

		if matchedKindIdx == -1 {
			return nil, fmt.Errorf("lexical error: unexpected character %q at offset %d", string(runes[offset]), offset)
		}

		kind := config.Kinds[matchedKindIdx]
		matchLen := len([]rune(longestMatch))
		matchLin := strings.Count(longestMatch, "\n")

		if config.DoNotSkip || !kind.Skip {
			tokens = append(tokens, Token[T]{
				Body: longestMatch,
				Kind: kind.Kind,
				Span: Span{
					LineStart: line,
					LineEnd:   line + matchLin,

					OffstStart: offset,
					OffstEnd:   offset + matchLen,
				},
			})
		}

		line += matchLin
		offset += matchLen
	}

	return tokens, nil
}

func RegexFromWords(items []string) string {
	sort.Slice(items, func(a, b int) bool { return len(items[a]) > len(items[b]) })
	return `\b(` + strings.Join(items, `|`) + `)\b`
}
func RegexFromSymbols(items []string) string {
	sort.Slice(items, func(a, b int) bool { return len(items[a]) > len(items[b]) })
	for i, v := range items {
		items[i] = regexp2.Escape(v)
	}
	return `(` + strings.Join(items, `)|(`) + `)`
}
