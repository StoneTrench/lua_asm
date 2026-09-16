package parser

import "fmt"

type Span struct {
	LineStart, LineEnd   int
	OffstStart, OffstEnd int
}

func (s Span) Envelop(other Span) Span {
	return Span{
		OffstStart: min(s.OffstStart, other.OffstStart),
		OffstEnd:   max(s.OffstEnd, other.OffstEnd),
		LineStart:  min(s.LineStart, other.LineStart),
		LineEnd:    max(s.LineEnd, other.LineEnd),
	}
}

func (s Span) Combine(spans []Span) Span {
	for _, n := range spans {
		s = s.Envelop(n)
	}
	return s
}

func CombineSpans[T interface{ GetSpan() Span }](nodes []T) Span {
	spn := Span{}

	for _, n := range nodes {
		spn = spn.Envelop(n.GetSpan())
	}

	return spn
}

func (s Span) String() string {
	return fmt.Sprintf("line %d, offst %d", s.LineStart, s.OffstStart)
}

func (s Span) SourceString(source string) string {
	return source[s.OffstStart:s.OffstEnd]
}

func (s Span) Length() int {
	return s.OffstEnd - s.OffstStart
}
