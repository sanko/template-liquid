use strict;
use warnings;
use lib qw[../../lib ../../blib/lib];
use Test::More;
use Template::Liquid;

# break, continue and comment named their node from a $1 left by the regex
# that used to match each tag; with the linear match_tag it was undefined.
my @warnings;
local $SIG{__WARN__} = sub { push @warnings, @_ };
for my $src ('{% for i in (1..2) %}{% break %}{% endfor %}',
             '{% for i in (1..2) %}{% continue %}{% endfor %}',
             'a{% comment %}x{% endcomment %}b'
    )
{   Template::Liquid->parse($src)->render;
}
is_deeply \@warnings, [],
    'break, continue and comment parse without warnings';
done_testing;
