package parser

import "fmt"

type Span struct {
	lstart, lstop int
	ostart, ostop int
}

func (s Span) Envelop(other Span) Span {
	return Span{
		ostart: min(s.ostart, other.ostart),
		ostop:  max(s.ostop, other.ostop),
		lstart: min(s.lstart, other.lstart),
		lstop:  max(s.lstop, other.lstop),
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
	return fmt.Sprintf("line %d, offst %d", s.lstart, s.ostart)
}
