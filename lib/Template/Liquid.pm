use v5.40;
use experimental qw[class builtin];
use lib '../../lib';
#
class Template::Liquid v2.0.0 {
    use Template::Liquid::Utility;
    use Data::Dump;
    #
    field $break    : reader : writer = false;
    field $continue : reader : writer = false;
    field %tags     : reader;
    field %filters  : reader;
    field $line     : reader = 1;
    field $column   : reader = 0;
    #
    sub parse( $class, $template ) {
        my @tokens = Template::Liquid::Utility::tokenize($template);
        ddx \@tokens;
        __PACKAGE__->new();
    }

    method render(%assigns) {
    }
};
#
my $template = Template::Liquid->parse(<<~'END');
    Hi!
     {% for x in (1..3) reversed %}{{ x }}, {% endfor %}{{ some.text }}
    END
say $template->render;
1;
__END__
=encoding utf-8

=head1 NAME

Template::Liquid - ...

=head1 SYNOPSIS

    use Template::Liquid;
    ...;

=head1 DESCRIPTION

...

=head1 See Also

TODO

=head1 LICENSE

This software is Copyright (c) 2026 by Sanko Robinson E<lt>30663+sanko@users.noreply.github.comE<gt>.

This is free software, licensed under:

  The Artistic License 2.0 (GPL Compatible)

See the F<LICENSE> file for full text.

=head1 AUTHOR

Sanko Robinson - https://github.com/sanko/

=begin stopwords


=end stopwords

=cut
