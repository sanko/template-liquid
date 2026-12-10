use v5.40;
use experimental qw[class builtin];
use lib '../../lib';
#
class Template::Liquid v2.0.0 {
    use Template::Liquid::Utility;
    field $tokens : param = [];

    # Class method constructor
    sub parse ( $class, $template ) {
        my @toks = Template::Liquid::Utility::tokenize($template);
        return $class->new( tokens => \@toks );
    }

    # Example render method
    method render (%assigns) {
        use Data::Dump;
        ddx $tokens;
        return join '', $tokens->@*;
    }
} my $template = Template::Liquid->parse(<<~'END');
    Hi!
    {% for x in (1..3) reversed %}{{ x }}, {% endfor %}{{ some.text }}
    END
say $template->render;
1;
