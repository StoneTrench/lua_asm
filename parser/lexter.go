package parser

import (
	"fmt"
	"regexp"
	"strconv"
	"strings"
)

type Token struct {
	Body   string
	Kind   int
	Offset int
}

type LexerOptions struct {
	Kinds []string
	Skip  []bool
}

func Lexer(chunk string, config *LexerOptions) []Token {
	var str strings.Builder
	for i, v := range config.Kinds {
		if i != 0 {
			str.WriteString("|")
		}
		fmt.Fprintf(&str, "(?P<k%d>%s)", i, v)
	}

	match := regexp.MustCompile(str.String())

	groupNames := match.SubexpNames()
	results := match.FindAllStringSubmatchIndex(chunk, -1)

	tokens := []Token{}
	for _, r := range results {
		var matchedKind int
		for j := 1; j < len(r)/2; j++ {
			if r[j*2] != -1 {
				kindIdx, _ := strconv.Atoi(groupNames[j][1:])
				matchedKind = kindIdx
				break
			}
		}

		if !config.Skip[matchedKind] {
			tok := Token{
				Body:   chunk[r[0]:r[1]],
				Kind:   matchedKind,
				Offset: r[0],
			}

			tokens = append(tokens, tok)
		}
	}

	return tokens
}
