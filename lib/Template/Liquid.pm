use v5.40;
use experimental qw[class builtin];
use lib '../../lib';
use Template::Liquid::Condition;
use Template::Liquid::Context;
use Template::Liquid::Expression;
use Template::Liquid::FileSystem;
use Template::Liquid::Filters;
use Template::Liquid::Utility;

package Template::Liquid::Control::Break {
    sub new ($class) { bless {}, $class }
}

package Template::Liquid::Control::Continue {
    sub new ($class) { bless {}, $class }
}

class Template::Liquid::Exception::Syntax {
    field $message : param : reader;
    field $line    : param : reader = undef;
    field $col     : param : reader = undef;

    method to_string () {
        my $loc = ( defined $line && defined $col ) ? " at line $line, column $col" : "";
        return "Liquid Syntax Error: $message$loc\n";
    }
}

class Template::Liquid::Exception::Runtime {
    field $message : param : reader;

    method to_string () {
        return "Liquid Runtime Error: $message\n";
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
        return $val ? 'true' : 'false' if builtin::is_bool($val);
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

class Template::Liquid::Node::Capture {
    field $var_name : param;
    field $body : param = [];

    method render ($context) {
        my $captured = join '', map { $_->render($context) } @$body;
        $context->set( $var_name, $captured );
        return '';
    }
}

class Template::Liquid::Node::Increment {
    field $var_name : param;
    method render ($context) { return $context->increment($var_name); }
}

class Template::Liquid::Node::Decrement {
    field $var_name : param;
    method render ($context) { return $context->decrement($var_name); }
}

class Template::Liquid::Node::Cycle {
    field $group_expr : param = undef;    # Template::Liquid::Expression or undef
    field $items      : param = [];       # Array of Template::Liquid::Expression

    method render ($context) {
        return '' unless @$items;
        my $group = defined $group_expr ? $group_expr->evaluate($context) : join( ':', map { $_->raw } @$items );
        my $idx   = $context->cycle_step( "$group", scalar @$items );
        my $val   = $items->[$idx]->evaluate($context);
        return '' unless defined $val;
        return "$val";
    }
}
class Template::Liquid::Node::Break {
    method render ($context) { die Template::Liquid::Control::Break->new }
}

class Template::Liquid::Node::Continue {
    method render ($context) { die Template::Liquid::Control::Continue->new }
}

class Template::Liquid::Node::If {
    field $branches  : param = [];
    field $else_body : param = [];

    method render ($context) {
        for my $branch (@$branches) {
            if ( $branch->{condition}->evaluate($context) ) {
                return join '', map { $_->render($context) } $branch->{body}->@*;
            }
        }
        if (@$else_body) {
            return join '', map { $_->render($context) } @$else_body;
        }
        return '';
    }
}

class Template::Liquid::Node::Case {
    field $target_expr : param;
    field $branches    : param = [];    # Array of { values => [ Expr, ... ], body => [ Node, ... ] }
    field $else_body   : param = [];

    method render ($context) {
        my $target_val = $target_expr->evaluate($context);
        for my $branch (@$branches) {
            for my $val_expr ( @{ $branch->{values} } ) {
                my $match_val = $val_expr->evaluate($context);
                my $matched   = false;
                if ( defined $target_val && defined $match_val ) {
                    $matched = ( "$target_val" eq "$match_val" );
                }
                elsif ( !defined $target_val && !defined $match_val ) {
                    $matched = true;
                }
                if ($matched) {
                    return join '', map { $_->render($context) } $branch->{body}->@*;
                }
            }
        }
        if (@$else_body) {
            return join '', map { $_->render($context) } @$else_body;
        }
        return '';
    }
}
class Template::Liquid::Node::For {
    field $item_name   : param;
    field $collection  : param;
    field $reversed    : param = false;
    field $limit_expr  : param = undef;
    field $offset_expr : param = undef;
    field $body        : param = [];
    field $else_body   : param = [];

    method render ($context) {
        my @items;
        if ( $collection =~ /^\((.*?)\.\.(.*?)\)$/ ) {
            my $from = $context->resolve($1) // 0;
            my $to   = $context->resolve($2) // 0;
            @items = ( $from .. $to );
        }
        else {
            my $val = $context->resolve($collection);
            @items = @$val if defined $val && ref $val eq 'ARRAY';
        }
        if ( defined $offset_expr ) {
            my $offset = $context->resolve($offset_expr) // 0;
            if ( $offset >= @items ) {
                @items = ();
            }
            elsif ( $offset > 0 ) {
                @items = @items[ $offset .. $#items ];
            }
        }
        if ( defined $limit_expr ) {
            my $limit = $context->resolve($limit_expr);
            if ( defined $limit && $limit >= 0 && @items > $limit ) {
                splice @items, $limit;
            }
        }
        @items = reverse @items if $reversed;
        if ( !@items ) {
            return join '', map { $_->render($context) } @$else_body;
        }
        my $length = scalar @items;
        my $output = '';
        for ( my $i = 0; $i < $length; $i++ ) {
            my $forloop = {
                name       => "$item_name-$collection",
                length     => $length,
                index      => $i + 1,
                index0     => $i,
                rindex     => $length - $i,
                rindex0    => $length - $i - 1,
                first      => ( $i == 0       ? true : false ),
                last       => ( $i == $#items ? true : false ),
                parentloop => $context->resolve('forloop')
            };
            $context->push_scope( { $item_name => $items[$i], forloop => $forloop } );
            my $iteration_output = '';
            try {
                for my $node (@$body) {
                    $iteration_output .= $node->render($context);
                }
            }
            catch ($e) {
                if ( ref $e eq 'Liquid::Control::Break' ) {
                    $output .= $iteration_output;
                    $context->pop_scope;
                    last;
                }
                elsif ( ref $e eq 'Liquid::Control::Continue' ) {
                    $output .= $iteration_output;
                    $context->pop_scope;
                    next;
                }
                else {
                    $context->pop_scope;
                    die $e;
                }
            }
            $output .= $iteration_output;
            $context->pop_scope;
        }
        return $output;
    }
}

class Template::Liquid::Node::Render {
    field $template_name : param;
    field $params        : param = [];      # Array of [ $key, $expr ]
    field $for_target    : param = undef;
    field $for_alias     : param = undef;

    method render ($context) {
        my $fs = $context->file_system;
        die "Liquid Error: No FileSystem configured to render partial '$template_name'\n" unless defined $fs;
        my $partial = $fs->get_template($template_name);

        # Base assigns for the child (isolated scope)
        my %base_child_assigns;
        for my $pair (@$params) {
            my ( $key, $expr_obj ) = @$pair;
            $base_child_assigns{$key} = $expr_obj->evaluate($context);
        }

        # Render as collection loop if "for <collection> as <alias>" was specified
        if ( defined $for_target ) {
            my $val    = $context->resolve($for_target);
            my @items  = ( defined $val && ref $val eq 'ARRAY' ) ? @$val : ();
            my $length = scalar @items;
            my $output = '';
            for ( my $i = 0; $i < $length; $i++ ) {
                my %iteration_assigns = %base_child_assigns;
                $iteration_assigns{$for_alias} = $items[$i];
                $iteration_assigns{forloop} = {
                    name   => "$for_alias-$for_target",
                    length => $length,
                    index  => $i + 1,
                    index0 => $i,
                    first  => ( $i == 0       ? true : false ),
                    last   => ( $i == $#items ? true : false )
                };
                my $child_context = $context->new_isolated_child( \%iteration_assigns );
                $output .= $partial->render_with_context($child_context);
            }
            return $output;
        }

        # Standard single isolated partial render
        my $child_context = $context->new_isolated_child( \%base_child_assigns );
        return $partial->render_with_context($child_context);
    }
}

class Template::Liquid {
    field $nodes : param = [];

    sub parse ( $class, $source ) {
        my @tokens = Template::Liquid::Utility::tokenize($source);
        Template::Liquid::Utility::trim_whitespace( \@tokens );
        my $ast = $class->parse_node_list( \@tokens );
        return $class->new( nodes => $ast );
    }

    sub parse_node_list ( $class, $tokens_ref, $stop_regex = undef ) {
        my @nodes;
        while (@$tokens_ref) {
            my $token = $tokens_ref->[0];
            if ( $stop_regex && $token =~ $stop_regex ) {
                last;
            }
            shift @$tokens_ref;

            # Variables: {{ ... }}
            if ( $token =~ /^\{\{-?\s*(.*?)\s*-?\}\}$/s ) {
                push @nodes, Template::Liquid::Node::Variable->new( expression => Template::Liquid::Expression->new( raw => $1 ) );
            }

            # Tags: {% ... %}
            elsif ( $token =~ /^\{%-?\s*(.*?)\s*-?\%\}$/s ) {
                my $tag_body = $1;
                if ( $tag_body =~ /^assign\s+(\w+)\s*=\s*(.*)$/s ) {
                    push @nodes, Template::Liquid::Node::Assign->new( var_name => $1, expression => Template::Liquid::Expression->new( raw => $2 ) );
                }
                elsif ( $tag_body =~ /^capture\s+(\w+)$/ ) {
                    my $var_name = $1;
                    my $body     = $class->parse_node_list( $tokens_ref, qr/^\{%-?\s*endcapture\b/ );
                    shift @$tokens_ref if @$tokens_ref;
                    push @nodes, Template::Liquid::Node::Capture->new( var_name => $var_name, body => $body );
                }
                elsif ( $tag_body =~ /^increment\s+(\w+)$/ ) {
                    push @nodes, Template::Liquid::Node::Increment->new( var_name => $1 );
                }
                elsif ( $tag_body =~ /^decrement\s+(\w+)$/ ) {
                    push @nodes, Template::Liquid::Node::Decrement->new( var_name => $1 );
                }

                # {% cycle [group:] item1, item2, ... %}
                elsif ( $tag_body =~ /^cycle\s+(?:("[^"]+"|'[^']+'|[\w\-]+)\s*:\s*)?(.*)$/s ) {
                    my $group_raw  = $1;
                    my $items_raw  = $2;
                    my $group_expr = defined $group_raw ? Template::Liquid::Expression->new( raw => $group_raw ) : undef;
                    my @items;
                    for my $val_str ( Template::Liquid::Utility::split_outside_quotes( ',', $items_raw ) ) {
                        push @items, Template::Liquid::Expression->new( raw => $val_str );
                    }
                    push @nodes, Template::Liquid::Node::Cycle->new( group_expr => $group_expr, items => \@items );
                }
                elsif ( $tag_body =~ /^raw$/ ) {
                    my $raw_content = '';
                    while (@$tokens_ref) {
                        my $tok = shift @$tokens_ref;
                        last if $tok =~ /^\{%-?\s*endraw\s*-?\%\}$/;
                        $raw_content .= $tok;
                    }
                    push @nodes, Template::Liquid::Node::Text->new( text => $raw_content );
                }
                elsif ( $tag_body =~ /^echo\s+(.*)$/s ) {
                    push @nodes, Template::Liquid::Node::Variable->new( expression => Template::Liquid::Expression->new( raw => $1 ) );
                }
                elsif ( $tag_body =~ /^break$/ ) {
                    push @nodes, Template::Liquid::Node::Break->new;
                }
                elsif ( $tag_body =~ /^continue$/ ) {
                    push @nodes, Template::Liquid::Node::Continue->new;
                }
                elsif ( $tag_body =~ /^comment\b/ ) {
                    while (@$tokens_ref) {
                        my $next = shift @$tokens_ref;
                        last if $next =~ /^\{%-?\s*endcomment\s*-?\%\}$/;
                    }
                }

                # {% render "partial_name" [for collection as alias] [, key: expr, ...] %}
                elsif ( $tag_body =~ /^render\s+("[^"]+"|'[^']+'|[\w\-\/\.]+)(?:[,\s]+(.*))?$/s ) {
                    my $template_name = $1;
                    my $rest          = $2 // '';
                    $template_name =~ s/^['"]|['"]$//g;
                    my ( $for_target, $for_alias );
                    if ( $rest =~ s/\bfor\s+([^\s,]+)\s+as\s+(\w+)\b// ) {
                        ( $for_target, $for_alias ) = ( $1, $2 );
                    }
                    my @params;
                    $rest =~ s/^[,\s]+|[,\s]+$//g;
                    if ( length $rest ) {
                        for my $pair ( Template::Liquid::Utility::split_outside_quotes( ',', $rest ) ) {
                            if ( $pair =~ /^(\w+)\s*:\s*(.*)$/ ) {
                                push @params, [ $1, Template::Liquid::Expression->new( raw => $2 ) ];
                            }
                        }
                    }
                    push @nodes,
                        Template::Liquid::Node::Render->new(
                        template_name => $template_name,
                        params        => \@params,
                        for_target    => $for_target,
                        for_alias     => $for_alias
                        );
                }
                # {% case target %}
                elsif ( $tag_body =~ /^case\s+(.*)$/s ) {
                    my $target_expr   = Template::Liquid::Expression->new( raw => $1 );
                    my $case_boundary = qr/^\{%-?\s*(when\b|else\b|endcase\b)/;

                    # Discard any leading text/whitespace between {% case %} and the first {% when %}
                    $class->parse_node_list( $tokens_ref, $case_boundary );
                    my @branches;
                    my $else_body = [];
                    while (@$tokens_ref) {
                        my $boundary_token = shift @$tokens_ref;
                        if ( $boundary_token =~ /^\{%-?\s*when\s+(.*?)\s*-?\%\}$/s ) {
                            my @val_exprs;
                            for my $raw_val ( Template::Liquid::Utility::split_outside_quotes( ',', $1 ) ) {
                                push @val_exprs, Template::Liquid::Expression->new( raw => $raw_val );
                            }
                            my $branch_body = $class->parse_node_list( $tokens_ref, $case_boundary );
                            push @branches, { values => \@val_exprs, body => $branch_body };
                        }
                        elsif ( $boundary_token =~ /^\{%-?\s*else\s*-?\%\}$/ ) {
                            $else_body = $class->parse_node_list( $tokens_ref, qr/^\{%-?\s*endcase\b/ );
                            shift @$tokens_ref if @$tokens_ref;    # Consume endcase
                            last;
                        }
                        elsif ( $boundary_token =~ /^\{%-?\s*endcase\s*-?\%\}$/ ) {
                            last;
                        }
                    }
                    push @nodes, Template::Liquid::Node::Case->new( target_expr => $target_expr, branches => \@branches, else_body => $else_body );
                }
                elsif ( $tag_body =~ /^(if|unless)\s+(.*)$/s ) {
                    my ( $type, $condition_str ) = ( $1, $2 );
                    my $end_tag = "end$type";
                    my @branches;
                    my $else_body = [];
                    my $cond_obj  = Template::Liquid::Condition->new( raw => $condition_str );
                    if ( $type eq 'unless' ) {
                        my $orig = $cond_obj;
                        $cond_obj = bless { eval_sub => sub ($ctx) { !$orig->evaluate($ctx) } }, 'Liquid::InvertedCondition';
                    }
                    my $branch_regex = qr/^\{%-?\s*(elsif\b.*?|else\b|$end_tag\b)/;
                    my $current_body = $class->parse_node_list( $tokens_ref, $branch_regex );
                    push @branches, { condition => $cond_obj, body => $current_body };
                    while (@$tokens_ref) {
                        my $boundary_token = shift @$tokens_ref;
                        if ( $boundary_token =~ /^\{%-?\s*elsif\s+(.*?)\s*-?\%\}$/s ) {
                            my $elsif_cond = Template::Liquid::Condition->new( raw => $1 );
                            my $elsif_body = $class->parse_node_list( $tokens_ref, $branch_regex );
                            push @branches, { condition => $elsif_cond, body => $elsif_body };
                        }
                        elsif ( $boundary_token =~ /^\{%-?\s*else\s*-?\%\}$/s ) {
                            my $stop_at_end = qr/^\{%-?\s*$end_tag\b/;
                            $else_body = $class->parse_node_list( $tokens_ref, $stop_at_end );
                            shift @$tokens_ref if @$tokens_ref;
                            last;
                        }
                        elsif ( $boundary_token =~ /^\{%-?\s*$end_tag\s*-?\%\}$/ ) {
                            last;
                        }
                    }
                    push @nodes, Template::Liquid::Node::If->new( branches => \@branches, else_body => $else_body );
                }
                elsif ( $tag_body =~ /^for\s+(\w+)\s+in\s+(\([^)]+\)|[^\s]+)(?:\s+(.*))?$/s ) {
                    my ( $item_name, $collection, $modifiers ) = ( $1, $2, $3 // '' );
                    my $reversed    = $modifiers =~ /\breversed\b/         ? true : false;
                    my $limit_expr  = $modifiers =~ /\blimit:\s*([^\s]+)/  ? $1   : undef;
                    my $offset_expr = $modifiers =~ /\boffset:\s*([^\s]+)/ ? $1   : undef;
                    my $for_regex   = qr/^\{%-?\s*(else\b|endfor\b)/;
                    my $body        = $class->parse_node_list( $tokens_ref, $for_regex );
                    my $else_body   = [];
                    if (@$tokens_ref) {
                        my $boundary = shift @$tokens_ref;
                        if ( $boundary =~ /^\{%-?\s*else\s*-?\%\}$/ ) {
                            $else_body = $class->parse_node_list( $tokens_ref, qr/^\{%-?\s*endfor\b/ );
                            shift @$tokens_ref if @$tokens_ref;
                        }
                    }
                    push @nodes,
                        Template::Liquid::Node::For->new(
                        item_name   => $item_name,
                        collection  => $collection,
                        reversed    => $reversed,
                        limit_expr  => $limit_expr,
                        offset_expr => $offset_expr,
                        body        => $body,
                        else_body   => $else_body
                        );
                }
                else {
                    die "Liquid syntax error: Unsupported or invalid tag '\{\% $tag_body \%\}'\n";
                }
            }

            # 3. Static Text
            else {
                if ( length $token ) {
                    push @nodes, Template::Liquid::Node::Text->new( text => $token );
                }
            }
        }
        return \@nodes;
    }

    method render_with_context ($context) {
        return join '', map { $_->render($context) } @$nodes;
    }

    method render (%assigns) {
        my $fs      = delete $assigns{file_system};
        my $context = Template::Liquid::Context->new( scopes => [ \%assigns ], file_system => $fs );
        return $self->render_with_context($context);
    }
}

package Template::Liquid::InvertedCondition {
    sub evaluate ( $self, $context ) { $self->{eval_sub}->($context) }
}

# -------------------------------------------------------------------------
# VERIFICATION & EXAMPLES
# -------------------------------------------------------------------------
my $template = Template::Liquid->parse(<<~'MAIN');
    === 1. CASE / WHEN STATEMENTS ===
    Food 1 (cake):
    {%- case snack1 %}
      {% when "cake" %}
        - Found a cake!
      {% when "cookie", "biscuit" %}
        - Found a biscuit/cookie!
      {% else %}
        - Other food!
    {%- endcase %}

    Food 2 (biscuit - multi-match branch):
    {%- case snack2 %}
      {% when "cake" %}
        - Found a cake!
      {% when "cookie", "biscuit" %}
        - Found a biscuit/cookie!
      {% else %}
        - Other food!
    {%- endcase %}

    Food 3 (apple - fallback to else):
    {%- case snack3 %}
      {% when "cake" %}
        - Found a cake!
      {% when "cookie", "biscuit" %}
        - Found a biscuit/cookie!
      {% else %}
        - Other food!
    {%- endcase %}

    === 2. CYCLE TAG ===
    Default cycle:
    {%- for i in (1..4) %}
      Row {{ i }}: {% cycle 'odd', 'even' %}
    {%- endfor %}

    Named cycle group:
    {%- for item in items %}
      {{ item }} color: {% cycle 'colors': 'red', 'green', 'blue' %}
    {%- endfor %}

    === 3. INCREMENT & DECREMENT ===
    Increment counter: {% increment counter %}, {% increment counter %}, {% increment counter %}
    Decrement counter: {% decrement counter %}, {% decrement counter %}, {% decrement counter %}
    MAIN
print $template->render( snack1 => 'cake', snack2 => 'biscuit', snack3 => 'apple', items => [ 'Apple', 'Banana', 'Cherry', 'Date' ] );
