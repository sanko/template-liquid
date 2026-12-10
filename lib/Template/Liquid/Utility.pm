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

    # Applies {{- -}} and {%- -%} trimming while respecting {% raw %} boundaries
    sub trim_whitespace ($tokens_ref) {
        my $in_raw = false;
        for ( my $i = 0; $i < @$tokens_ref; $i++ ) {
            my $tok = $tokens_ref->[$i];

            # Detect raw / endraw transitions
            if ( $tok =~ /^\{%-?\s*raw\s*-?\%\}$/ ) {
                $in_raw = true;
            }
            elsif ( $tok =~ /^\{%-?\s*endraw\s*-?\%\}$/ ) {
                $in_raw = false;
            }
            my $is_tag = ( $tok =~ /^(?:\{\{|\{%)/ );
            next unless $is_tag;

            # Skip trim detection for any tokens enclosed within {% raw %}
            next if $in_raw && $tok !~ /^\{%-?\s*raw\s*-?\%\}$/ && $tok !~ /^\{%-?\s*endraw\s*-?\%\}$/;

            # Leading trim marker: {{- or {%-
            if ( $tok =~ /^(?:\{\{-|\{%-)/ ) {
                if ( $i > 0 && $tokens_ref->[ $i - 1 ] !~ /^(?:\{\{|\{%)/ ) {
                    $tokens_ref->[ $i - 1 ] =~ s/\s+$//s;
                }
            }

            # Trailing trim marker: -}} or -%}
            if ( $tok =~ /(?:-\}\}|-%\})$/ ) {
                if ( $i < $#$tokens_ref && $tokens_ref->[ $i + 1 ] !~ /^(?:\{\{|\{%)/ ) {
                    $tokens_ref->[ $i + 1 ] =~ s/^\s+//s;
                }
            }
        }
    }

    # Splits string by delimiter only when delimiter is outside "..." or '...'
    sub split_outside_quotes ( $delimiter, $str ) {
        my @parts;
        my $current  = '';
        my $in_quote = '';
        my $len      = length($str);
        for ( my $i = 0; $i < $len; $i++ ) {
            my $char = substr( $str, $i, 1 );
            my $prev = $i > 0 ? substr( $str, $i - 1, 1 ) : '';
            if ($in_quote) {
                $current .= $char;
                $in_quote = '' if $char eq $in_quote && $prev ne '\\';
            }
            elsif ( $char eq '"' || $char eq "'" ) {
                $in_quote = $char;
                $current .= $char;
            }
            elsif ( $char eq $delimiter ) {
                push @parts, $current;
                $current = '';
            }
            else {
                $current .= $char;
            }
        }
        push @parts, $current if length($current);
        return map {s/^\s+|\s+$//gr} @parts;
    }

    # Liquid truthiness: ONLY undef and false are falsy. 0 and "" are truthy.
    sub is_truthy ($val) {
        return false unless defined $val;
        return false if builtin::is_bool($val) && !$val;
        return true;
    }
};
#
1
