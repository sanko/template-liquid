use v5.40;
#
package Template::Liquid::Utility v2.0.0 {
    our $TagStart              = qr/\{%-?/;
    our $TagEnd                = qr/-?%\}/;
    our $VariableStart         = qr/\{\{-?/;
    our $VariableEnd           = qr/-?\}\}/;
    our $VariableIncompleteEnd = qr/-?\}\}?/;
    my $PartialParser = qr/${TagStart}.*?${TagEnd}|${VariableStart}.*?${VariableIncompleteEnd}/s;
    my $AnyStart      = qr/\{\{|\{\%/;
    my $Tokenizer     = qr/(${PartialParser}|${AnyStart})/s;

    sub tokenize ( $template = '' ) {
        return grep {length} split $Tokenizer, $template;
    }
}
