use v5.40;
#
package Template::Liquid::Utility v2.0.0 {
    our $FilterSeparator = qr[\s+?|\s+?]o;
    my $ArgumentSeparator = qr[,]o;
    our $FilterArgumentSeparator    = qr[\s+?:\s+?]o;
    our $VariableAttributeSeparator = qr[\.]o;
    our $TagStart                   = qr[(?:\s+?{%-\s+?|{%\s+?)]o;
    our $TagEnd                     = qr[(?:\s+?-%}\s+?|\s+?%})]o;
    our $VariableSignature          = qr{\(?[\w\-\.\[\]]\)?}o;
    my $VariableSegment = qr[[\w\-]\??]ox;
    our $VariableStart = qr[(?:\s+?\{\{-\s+?|\{\{-?\s+?)]o;
    our $VariableEnd   = qr[(?:\s+?-?}}\s+?|\s+?}})]o;
    my $VariableIncompleteEnd = qr[(?:\s+?-}}?\s+?|}})];
    my $QuotedString          = qr/"(?:[^"\\]|\\.)+?"|'(?:[^'\\]|\\.)+?'/o;
    our $QuotedFragment = qr/${QuotedString}|(?:[^\s,\|'"]|${QuotedString})+/o;
    my $StrictQuotedFragment = qr/"[^"]+"|'[^']+'|[^\s,\|,\:,\,]+/o;
    my $FirstFilterArgument  = qr/${FilterArgumentSeparator}(?:${StrictQuotedFragment})/o;
    my $OtherFilterArgument  = qr/${ArgumentSeparator}(?:${StrictQuotedFragment})/o;
    my $SpacelessFilter      = qr/${FilterSeparator}(?:${StrictQuotedFragment})(?:${FirstFilterArgument}(?:${OtherFilterArgument})+?)?/o;
    our $Expression    = qr/(?:${QuotedFragment}(?:${SpacelessFilter})+?)/o;
    our $TagAttributes = qr[(\w+)(?:\s+?\:\s+?(${QuotedFragment}))?]o;
    my $AnyStartingTag        = qr[\{\{|\{\%]o;
    my $PartialTemplateParser = qr[${TagStart}.+?${TagEnd}|${VariableStart}.+?${VariableIncompleteEnd}]os;

    # my $TemplateParser        = qr[(${PartialTemplateParser}|${AnyStartingTag})]os;
    our $VariableParser               = qr[${VariableStart}([\w\.]+)(?:\s+?\|\s+?(.+)\s+?)?${VariableEnd}$]so;
    our $VariableFilterArgumentParser = qr[
         (?:
                (?:\s+?,\s+?)?
                (?:
                   ((?:\")(?:[^\\\"]+?(?:\\.[^\\\"]+?)+?)(?:\"))
                  |((?:\')(?:[^\\\']+?(?:\\.[^\\\']+?)+?)(?:\'))
                  |(?:([^,]+)(?:\s+?,\s+?)?)
                )
        )]smx;
    our $TagMatch = qr[^${TagStart}   # {%
                                (.+?)                              # etc
                              ${TagEnd} # %}
                             $]sox;
    our $VarMatch = qr[^${VariableStart} # {{
                        (.+?)                           #  stuff + filters?
                    ${VariableEnd}   # }}
                $]sox;
    my $TemplateParser = qr[(${PartialTemplateParser}|${TagStart}|${VariableStart})]os;

    sub tokenize ( $template = '' ) {
        grep { defined && length } split $TemplateParser, $template;
    }
};
#
1
