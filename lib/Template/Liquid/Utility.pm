use v5.40;
#
package Template::Liquid::Utility v2.0.0 {
    our $TagStart              = qr/\{%-?/;
    our $TagEnd                = qr/-?%\}/;
    our $VariableStart         = qr/\{\{-?/;
    our $VariableEnd           = qr/-?\}\}/;
    our $VariableIncompleteEnd = qr/-?\}\}?/;
    our $QuotedString          = qr/"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'/;
    our $QuotedFragment        = qr/${QuotedString}|(?:[^\s,\|'"]|${QuotedString})+/;
    our $FilterSeparator       = qr/\|/;
    our $ArgumentSeparator     = qr/,/;
    our $FilterArgSeparator    = qr/:/;
    my $PartialTemplateParser = qr/${TagStart}.*?${TagEnd}|${VariableStart}.*?${VariableIncompleteEnd}/s;
    my $AnyStartingTag        = qr/\{\{|\{\%/;
    my $TemplateParser        = qr/(${PartialTemplateParser}|${AnyStartingTag})/s;

    sub tokenize ( $template = '' ) {
        return grep {length} split $TemplateParser, $template;
    }
}
