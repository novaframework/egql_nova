-module(egql_nova_controller_tests).

-include_lib("eunit/include/eunit.hrl").

array_body_test() ->
    ?assertMatch({json, 400, _, #{errors := [_]}}, egql_nova_controller:graphql(#{body => ~"[1]"})).

array_json_test() ->
    ?assertMatch({json, 400, _, #{errors := [_]}}, egql_nova_controller:graphql(#{json => [1]})).

invalid_json_test() ->
    ?assertMatch({json, 400, _, #{errors := [_]}}, egql_nova_controller:graphql(#{body => ~"{"})).

number_query_test() ->
    Req = #{json => #{~"query" => 5}},
    ?assertMatch({json, 400, _, #{errors := [_]}}, egql_nova_controller:graphql(Req)).

parse_error_test() ->
    Req = #{json => #{~"query" => ~"{"}},
    ?assertMatch({json, 200, _, #{errors := [_]}}, egql_nova_controller:graphql(Req)).

graphiql_test() ->
    ?assertMatch(
        {status, 200, #{~"content-type" := ~"text/html"}, <<"<!DOCTYPE html>", _/binary>>},
        egql_nova_controller:graphiql(#{})
    ).
