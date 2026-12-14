<?php
/**
 * Explore Jawai — publishing lockdown (must-use plugin).
 *
 * Only users with the administrator role may create, edit, or publish posts.
 * Public registration and common abuse vectors are disabled.
 *
 * @package Explore_Jawai
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

/**
 * Only this WordPress login may publish (blocks new rogue administrator accounts).
 *
 * @return string
 */
function explore_jawai_allowed_publisher_login() {
	return apply_filters( 'explore_jawai_allowed_publisher_login', 'admin' );
}

/**
 * @param WP_User $user User.
 * @return bool
 */
function explore_jawai_is_trusted_publisher( $user ) {
	if ( ! $user instanceof WP_User ) {
		return false;
	}
	return $user->user_login === explore_jawai_allowed_publisher_login()
		&& in_array( 'administrator', (array) $user->roles, true );
}

/**
 * Never allow open registration (even if an option is toggled in the database).
 */
add_filter( 'pre_option_users_can_register', static fn() => '0', 99 );
add_filter( 'option_users_can_register', static fn() => '0', 99 );

/**
 * Strip post/media capabilities from every role except administrator.
 *
 * @param bool[]   $allcaps User capabilities.
 * @param string[] $caps    Required capability names.
 * @param array    $args    Capability check arguments.
 * @param WP_User  $user    User object.
 * @return bool[]
 */
function explore_jawai_security_limit_caps( $allcaps, $caps, $args, $user ) {
	if ( ! $user instanceof WP_User ) {
		return $allcaps;
	}
	if ( explore_jawai_is_trusted_publisher( $user ) ) {
		return $allcaps;
	}

	$blocked = array(
		'publish_posts',
		'edit_posts',
		'edit_others_posts',
		'delete_posts',
		'delete_others_posts',
		'create_posts',
		'edit_published_posts',
		'delete_published_posts',
		'upload_files',
		'edit_pages',
		'publish_pages',
		'delete_pages',
		'install_plugins',
		'activate_plugins',
		'install_themes',
		'edit_themes',
		'edit_plugins',
		'edit_users',
		'create_users',
		'delete_users',
		'promote_users',
	);

	foreach ( $blocked as $cap ) {
		$allcaps[ $cap ] = false;
	}

	return $allcaps;
}
add_filter( 'user_has_cap', 'explore_jawai_security_limit_caps', 99, 4 );

/**
 * REST API: only administrators may create or update posts/pages/users.
 *
 * @param WP_REST_Response|WP_Error|mixed $response Response.
 * @param array                            $handler  Route handler.
 * @param WP_REST_Request                  $request  Request.
 * @return WP_REST_Response|WP_Error|mixed
 */
function explore_jawai_security_rest_guard( $response, $handler, $request ) {
	if ( ! $request instanceof WP_REST_Request ) {
		return $response;
	}

	$method = strtoupper( $request->get_method() );
	if ( ! in_array( $method, array( 'POST', 'PUT', 'PATCH', 'DELETE' ), true ) ) {
		return $response;
	}

	$route = $request->get_route();
	if ( ! preg_match( '#^/wp/v2/(posts|pages|users|media)#', $route ) ) {
		return $response;
	}

	$current = wp_get_current_user();
	if ( ! is_user_logged_in() || ! explore_jawai_is_trusted_publisher( $current ) ) {
		return new WP_Error(
			'explore_jawai_forbidden',
			__( 'Only site administrators may change content via the API.', 'explore-jawai' ),
			array( 'status' => 403 )
		);
	}

	return $response;
}
add_filter( 'rest_request_before_callbacks', 'explore_jawai_security_rest_guard', 99, 3 );

/**
 * Hide user endpoints from visitors (reduces brute-force / enumeration).
 *
 * @param array $endpoints Registered REST routes.
 * @return array
 */
function explore_jawai_security_rest_users( $endpoints ) {
	if ( is_user_logged_in() && current_user_can( 'list_users' ) ) {
		return $endpoints;
	}
	unset( $endpoints['/wp/v2/users'], $endpoints['/wp/v2/users/(?P<id>[\d]+)'] );
	return $endpoints;
}
add_filter( 'rest_endpoints', 'explore_jawai_security_rest_users', 99 );

/** Disable XML-RPC (common brute-force and remote-publish vector). */
add_filter( 'xmlrpc_enabled', '__return_false' );

/**
 * Application passwords only for administrators.
 *
 * @param bool    $available Whether available for user.
 * @param WP_User $user      User.
 */
function explore_jawai_security_app_passwords( $available, $user ) {
	if ( explore_jawai_is_trusted_publisher( $user ) ) {
		return $available;
	}
	return false;
}
add_filter( 'wp_is_application_passwords_available_for_user', 'explore_jawai_security_app_passwords', 10, 2 );

/**
 * Block post/page saves from non-trusted accounts (including backdoor admins).
 *
 * @param array $data    Post data.
 * @param array $postarr Raw post array.
 * @return array|never
 */
function explore_jawai_security_block_untrusted_save( $data, $postarr ) {
	$type = $data['post_type'] ?? 'post';
	if ( ! in_array( $type, array( 'post', 'page' ), true ) ) {
		return $data;
	}
	if ( defined( 'DOING_AUTOSAVE' ) && DOING_AUTOSAVE ) {
		return $data;
	}
	if ( defined( 'WP_CLI' ) && WP_CLI ) {
		return $data;
	}
	$user = wp_get_current_user();
	if ( explore_jawai_is_trusted_publisher( $user ) ) {
		return $data;
	}
	if ( 0 === (int) ( $user->ID ?? 0 ) ) {
		return $data;
	}
	wp_die(
		esc_html__( 'Publishing is disabled for this account. Use the site owner login only.', 'explore-jawai' ),
		esc_html__( 'Not allowed', 'explore-jawai' ),
		array( 'response' => 403 )
	);
}
add_filter( 'wp_insert_post_data', 'explore_jawai_security_block_untrusted_save', 1, 2 );