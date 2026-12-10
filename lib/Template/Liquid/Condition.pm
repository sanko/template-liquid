use v5.40;
use experimental qw[class];
#
class Template::Liquid::Condition v2.0.0 {
    field $raw : param = '';

    method evaluate ($context) {
        my $str = $raw;
        $str =~ s/^\s+|\s+$//g;

        # Split on ' or '
        my @or_clauses = split /\s+\bor\b\s+/, $str;
        for my $or_clause (@or_clauses) {

            # Split on ' and '
            my @and_clauses = split /\s+\band\b\s+/, $or_clause;
            my $and_result  = true;
            for my $clause (@and_clauses) {
                unless ( $self->eval_clause( $clause, $context ) ) {
                    $and_result = false;
                    last;
                }
            }
            return true if $and_result;
        }
        return false;
    }

    method eval_clause ( $clause, $context ) {
        $clause =~ s/^\s+|\s+$//g;

        # Match: left_expr [op right_expr]
        if ( $clause =~ /^(.*?)\s*(==|!=|<>|<=|>=|<|>|\bcontains\b)\s*(.*)$/s ) {
            my ( $left_expr, $op, $right_expr ) = ( $1, $2, $3 );
            my $left  = $context->resolve($left_expr);
            my $right = $context->resolve($right_expr);

            # Handle 'empty' and 'blank' keywords
            if ( $right_expr eq 'empty' || $right_expr eq 'blank' ) {
                my $is_empty = !defined($left) || ( ref $left eq 'ARRAY' && !@$left ) || ( ref $left eq 'HASH' && !keys %$left ) || ( "$left" eq '' );
                my $is_blank = $is_empty || ( "$left" =~ /^\s*$/ );
                my $target   = ( $right_expr eq 'blank' ) ? $is_blank : $is_empty;
                return $op eq '==' ? $target : !$target;
            }
            if ( $op eq 'contains' ) {
                return false unless defined $left && defined $right;
                if ( ref $left eq 'ARRAY' ) {
                    for my $item (@$left) {
                        return true if defined $item && $item eq $right;
                    }
                    return false;
                }
                if ( ref $left eq 'HASH' ) {
                    return exists $left->{$right};
                }
                return index( "$left", "$right" ) != -1;
            }
            if ( $op eq '==' || $op eq '!=' ) {
                my $equal;
                if ( !defined $left || !defined $right ) {
                    $equal = ( !defined $left && !defined $right );
                }
                else {
                    $equal = ( "$left" eq "$right" );
                }
                return $op eq '==' ? $equal : !$equal;
            }

            # Relational comparisons (<, <=, >, >=)
            $left  //= 0;
            $right //= 0;
            return $left < $right  if $op eq '<';
            return $left <= $right if $op eq '<=';
            return $left > $right  if $op eq '>';
            return $left >= $right if $op eq '>=';
        }

        # Bare truthiness check: {% if user %}
        my $val = $context->resolve($clause);
        return Template::Liquid::Utility::is_truthy($val);
    }
};
#
1;
