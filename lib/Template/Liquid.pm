use v5.40;
use experimental qw[class];
use lib '../../lib';
#
package Template::Liquid::Filters {
    our %FILTERS = (

        # String filters
        upcase     => sub ( $val, @ ) { uc( $val // '' ) },
        downcase   => sub ( $val, @ ) { lc( $val // '' ) },
        capitalize => sub ( $val, @ ) { ucfirst( lc( $val // '' ) ) },
        strip      => sub ( $val, @ ) { ( $val // '' ) =~ s/^\s+|\s+$//gr },
        append     => sub ( $val, $s = '', @ ) { ( $val      // '' ) . $s },
        prepend    => sub ( $val, $p = '', @ ) { $p . ( $val // '' ) },
        replace    => sub ( $val, $s = '', $r = '', @ ) {
            my $str = $val // '';
            return $str if $s eq '';
            $str =~ s/\Q$s\E/$r/gr;
        },

        # Value default fallback
        default => sub ( $val, $default = '', @ ) {
            return $default if !defined($val) || $val eq '' || $val eq false;
            return $default if ref $val eq 'ARRAY' && !@$val;
            return $val;
        },

        # Array & Collection filters
        size => sub ( $val, @ ) {
            return 0 unless defined $val;
            return scalar(@$val)        if ref $val eq 'ARRAY';
            return scalar( keys %$val ) if ref $val eq 'HASH';
            return length($val);
        },
        join => sub ( $val, $sep = ' ', @ ) {
            return '' unless defined $val && ref $val eq 'ARRAY';
            return join( $sep, @$val );
        },
        first => sub ( $val, @ ) {
            return undef unless defined $val;
            return $val->[0] if ref $val eq 'ARRAY';
            return substr( $val, 0, 1 );
        },
        last => sub ( $val, @ ) {
            return undef unless defined $val;
            return $val->[-1] if ref $val eq 'ARRAY';
            return substr( $val, -1, 1 );
        },

        # Math filters
        plus       => sub ( $val, $n   = 0, @ ) { ( $val // 0 ) + $n },
        minus      => sub ( $val, $n   = 0, @ ) { ( $val // 0 ) - $n },
        times      => sub ( $val, $n   = 1, @ ) { ( $val // 0 ) * $n },
        divided_by => sub ( $val, $n   = 1, @ ) { $n == 0 ? 0 : ( ( $val // 0 ) / $n ) },
        round      => sub ( $val, $dec = 0, @ ) { sprintf( "%.*f", $dec, ( $val // 0 ) ) + 0 }
    );

    sub register ( $class, $name, $code ) {
        $FILTERS{$name} = $code;
    }

    sub apply ( $class, $name, $input, @args ) {
        return $FILTERS{$name}->( $input, @args ) if exists $FILTERS{$name};

        # Unknown filter's just return input unchanged until I get some sort of error system set up
        return $input;
    }
}

class Template::Liquid::Context {
    field $scopes : param = [];

    method set ( $key, $value ) {

        # Sets into innermost (local) scope
        $scopes->[-1]{$key} = $value;
    }

    method resolve ($expr) {
        return undef unless defined $expr;
        $expr =~ s/^\s+|\s+$//g;

        # Literals
        return $1        if $expr =~ /^"(.*)"$/s || $expr =~ /^'(.*)'$/s;
        return $expr + 0 if $expr =~ /^-?\d+(?:\.\d+)?$/;
        return true      if $expr eq 'true';
        return false     if $expr eq 'false';
        return undef     if $expr eq 'nil' || $expr eq 'null';

        # Variable resolution
        my @parts = split /\./, $expr;
        my $root  = shift @parts;
        my $val;
        my $found = false;
        for my $scope ( reverse @$scopes ) {
            if ( exists $scope->{$root} ) {
                $val   = $scope->{$root};
                $found = true;
                last;
            }
        }
        return undef unless $found;
        for my $part (@parts) {
            return undef unless defined $val;
            if ( ref $val eq 'HASH' && exists $val->{$part} ) {
                $val = $val->{$part};
            }
            elsif ( ref $val eq 'ARRAY' && $part =~ /^\d+$/ && $part < @$val ) {
                $val = $val->[$part];
            }
            else {
                return undef;
            }
        }
        return $val;
    }
    method push_scope ( $scope = {} ) { push @$scopes, $scope }
    method pop_scope                  { pop @$scopes }
}

class Template::Liquid::Expression {
    field $raw : param = '';
    field $root_expr;
    field @filter_chain;
    ADJUST {
        # Split expression by pipe outside of quotes
        my @pipeline = Template::Liquid::Utility::split_outside_quotes( '|', $raw );
        $root_expr = shift @pipeline // '';
        for my $segment (@pipeline) {

            # Filter's look like `name: arg1, arg2`
            if ( $segment =~ /^(\w+)(?:\s*:\s*(.*))?$/s ) {
                my ( $name, $args_raw ) = ( $1, $2 // '' );
                my @args;
                @args = Template::Liquid::Utility::split_outside_quotes( ',', $args_raw ) if length $args_raw;
                push @filter_chain, { name => $name, args => \@args };
            }
        }
    }

    method evaluate ($context) {
        my $value = $context->resolve($root_expr);
        for my $filter (@filter_chain) {
            my @resolved_args = map { $context->resolve($_) } $filter->{args}->@*;
            $value = Template::Liquid::Filters->apply( $filter->{name}, $value, @resolved_args );
        }
        return $value;
    }
}

class Template::Liquid::Node::Text {
    field $text : param = '';
    method render ($context) {$text}
}

class Template::Liquid::Node::Variable {
    field $expression : param;

    method render ($context) {
        my $val = $expression->evaluate($context);
        return '' unless defined $val;
        return join '', @$val if ref $val eq 'ARRAY';
        return $val ? 'true' : 'false' if ref \$val eq 'SCALAR';    # builtin boolean
        return "$val";
    }
}

class Template::Liquid::Node::Assign {
    field $var_name   : param;
    field $expression : param;

    method render ($context) {
        my $val = $expression->evaluate($context);
        $context->set( $var_name, $val );
        return '';
    }
}

class Template::Liquid {
    use Template::Liquid::Utility;
    field $nodes : param = [];

    sub parse ( $class, $source ) {
        my @tokens = Template::Liquid::Utility::tokenize($source);
        my @ast;
        while (@tokens) {
            my $token = shift @tokens;
            #
            if ( $token =~ /^\{\{-?\s*(.*?)\s*-?\}\}$/s ) {
                my $expr = Template::Liquid::Expression->new( raw => $1 );
                push @ast, Template::Liquid::Node::Variable->new( expression => $expr );
            }
            #
            elsif ( $token =~ /^\{%-?\s*(.*?)\s*-?\%\}$/s ) {
                my $tag_body = $1;
                if ( $tag_body =~ /^assign\s+(\w+)\s*=\s*(.*)$/s ) {
                    my ( $var, $expr_raw ) = ( $1, $2 );
                    push @ast,
                        Template::Liquid::Node::Assign->new( var_name => $var, expression => Template::Liquid::Expression->new( raw => $expr_raw ) );
                }
                elsif ( $tag_body =~ /^echo\s+(.*)$/s ) {
                    push @ast, Template::Liquid::Node::Variable->new( expression => Template::Liquid::Expression->new( raw => $1 ) );
                }
                elsif ( $tag_body =~ /^comment\b/ ) {
                    while (@tokens) {
                        my $next = shift @tokens;
                        last if $next =~ /^\{%-?\s*endcomment\s*-?\%\}$/;
                    }
                }
                else {
                    warn "Unsupported tag: $tag_body\n";
                }
            }
            else {
                push @ast, Template::Liquid::Node::Text->new( text => $token );
            }
        }
        return $class->new( nodes => \@ast );
    }

    method render (%assigns) {
        my $context = Template::Liquid::Context->new( scopes => [ \%assigns ] );
        return join '', map { $_->render($context) } $nodes->@*;
    }
}
#
Template::Liquid::Filters->register(
    exclaim => sub ( $val, $count = 1, @ ) {
        return ( $val // '' ) . ( '!' x $count );
    }
);
my $src = <<~'END';
    {% comment %} This comment should vanish completely {% endcomment %}
    {% assign greeting = "welcome to liquid" | capitalize %}
    {% assign price = 19.995 %}
    {% assign items = raw_items | join: ", " %}
    Greeting: {{ greeting | exclaim: 3 }}
    Fallback: {{ missing_val | default: "Anonymous" | upcase }}
    Rounding: {{ price | round: 2 }}
    Items:    {{ items }}
    Echo tag: {% echo greeting | downcase %}
    END
my $template = Template::Liquid->parse($src);
print $template->render( raw_items => [ 'Apples', 'Oranges', 'Pears' ] );
