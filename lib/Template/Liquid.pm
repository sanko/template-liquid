use v5.40;
use experimental qw[class];
use lib '../../lib';
#
class Template::Liquid::Node::Text {
    field $text : param = '';
    method render ($context) {$text}
}

class Template::Liquid::Node::Variable {
    field $raw : param = '';

    method render ($context) {
        my $expr = $raw;
        $expr =~ s/^\{\{-?\s*//;
        $expr =~ s/\s*-?\}\}$//;
        my $val = $context->resolve($expr);
        return '' unless defined $val;
        return "$val";
    }
}

class Template::Liquid::Context {
    field $scopes : param = [];

    method resolve ($expr) {
        $expr =~ s/^\s+|\s+$//g;
        return undef     if $expr eq 'nil' || $expr eq 'null';               # null literal
        return $1        if $expr =~ /^"(.*)"$/s || $expr =~ /^'(.*)'$/s;    # string literals
        return $expr + 0 if $expr =~ /^-?\d+(?:\.\d+)?$/;                    # numeric literals
        return true      if $expr eq 'true';                                 # bools
        return false     if $expr eq 'false';

        # Dot-notation variable lookup ("user.name" or "posts.0.title")
        my ( $root, @parts ) = split /\./, $expr;

        # Find root variable in current scopes (inner to outer)
        my $val;
        my $found = false;
        for my $scope ( reverse @$scopes ) {
            if ( exists $scope->{$root} ) {
                $val   = $scope->{$root};
                $found = true;
                last;    # Exits the loop cleanly
            }
        }
        return undef unless $found;

        # Traverse nested keys/indexes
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
#
class Template::Liquid {
    use Template::Liquid::Utility;
    field $nodes : param = [];

    sub parse ( $class, $source ) {
        my @tokens = Template::Liquid::Utility::tokenize($source);
        my @ast;
        for my $token (@tokens) {
            if ( $token =~ /^\{\{/ ) {
                push @ast, Template::Liquid::Node::Variable->new( raw => $token );
            }
            elsif ( $token =~ /^\{%/ ) {

                # TODO: actual tags...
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
my $template = Template::Liquid->parse(<<~'END');
    Hello, {{ user.name }}!
    You have {{ user.unread_count }} messages.
    First notification: {{ notifications.0 }}
    Static string: {{ "Liquid Rocks!" }}
    END
say $template->render( user => { name => 'Alice', unread_count => 3 }, notifications => [ 'System update at 10:00', 'New login' ] );
