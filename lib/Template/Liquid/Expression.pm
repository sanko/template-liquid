use v5.40;
use experimental qw[class];
#
class Template::Liquid::Expression v2.0.0 {
    field $raw : param : reader = '';
    field $root_expr;
    field @filter_chain;
    ADJUST {
        my @pipeline = Template::Liquid::Utility::split_outside_quotes( '|', $raw );
        $root_expr = shift @pipeline // '';
        for my $segment (@pipeline) {
            if ( $segment =~ /^(\w+)(?:\s*:\s*(.*))?$/s ) {
                my ( $name, $args_raw ) = ( $1, $2 // '' );
                my @args;
                if ( length $args_raw ) {
                    @args = Template::Liquid::Utility::split_outside_quotes( ',', $args_raw );
                }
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
};
#
1;
