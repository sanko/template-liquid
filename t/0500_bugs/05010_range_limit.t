use strict;
use warnings;
use lib qw[../../lib ../../blib/lib];
use Test::More;
use Template::Liquid;

# A range was built as a whole list before anything read it, so
# (1..10000000000) filled memory. It now stops at a limit, lowered here so a
# regression fails rather than allocating.
local $Template::Liquid::Context::MAX_RANGE = 1000;

sub render {
    my ($src, %vars) = @_;
    local $SIG{__WARN__} = sub { };
    my $out = eval { Template::Liquid->parse($src)->render(%vars) };
    return defined $out ? $out : "died: $@";
}
like render('{% for i in (1..1001) limit:1 %}{{ i }}{% endfor %}'),
    qr/^died: Template::Liquid::Error \[Range\]: Range \(1\.\.1001\) has more than 1000 elements/,
    'a range over the limit is a Range error';
like render('{% assign r = (1..1001) %}{{ r | size }}'),
    qr/^died: .*\[Range\]/,
    'assigned too';
is render('{% assign r = (1..1000) %}{{ r | size }}'), '1000',
    'a range at the limit is built';
like render("{% for i in ($_) limit:1 %}{% endfor %}"),
    qr/^died: .*\[Range\]/, "($_) is limited too"
    for '+1..5000', '1.0..5000', '1..5000.0', '"a".."zzz"';
is render(q[{% for i in ('00'..'03') %}{{ i }},{% endfor %}]),
    '00,01,02,03,', 'a range is still the list Perl gives: text';
is render('{% for i in (1.5..3) %}{{ i }},{% endfor %}'), '1,2,3,',
    'fractions';
is render('{% for i in (undefined..1) %}{{ i }},{% endfor %}'), '0,1,',
    'an undefined end';
is render('{% for i in (5..1) %}x{% else %}none{% endfor %}'), 'none',
    'and a range that counts down, which is empty';
done_testing;
