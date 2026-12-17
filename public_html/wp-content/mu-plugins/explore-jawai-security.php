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

	/*
	 * Site owner login must never be locked out of wp-admin if role meta was corrupted
	 * (e.g. after manual DB edits). Restore full administrator capabilities from the role.
	 */
	if ( $user->user_login === explore_jawai_allowed_publisher_login() ) {
		$admin_role = get_role( 'administrator' );
		if ( $admin_role && ! empty( $admin_role->capabilities ) ) {
			return array_merge( $allcaps, $admin_role->capabilities );
		}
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

	/*
	 * Any administrator must see the full Posts list in wp-admin (all authors/statuses).
	 * Only the trusted login may save/publish (wp_insert_post_data + blocked caps above).
	 */
	if ( in_array( 'administrator', (array) $user->roles, true ) ) {
		$allcaps['edit_posts']             = true;
		$allcaps['edit_others_posts']      = true;
		$allcaps['edit_published_posts']   = true;
		$allcaps['edit_private_posts']     = true;
		$allcaps['read_private_posts']     = true;
		$allcaps['read']                   = true;
	}

	return $allcaps;
}
add_filter( 'user_has_cap', 'explore_jawai_security_limit_caps', 99, 4 );

/**
 * Administrators should always query all posts on Posts → All Posts (not "Mine" only).
 *
 * @param WP_Query $query Main admin query.
 */
function explore_jawai_admin_posts_list_query( $query ) {
	if ( ! is_admin() || ! $query->is_main_query() ) {
		return;
	}

	global $pagenow;
	if ( 'edit.php' !== $pagenow ) {
		return;
	}

	$post_type = $query->get( 'post_type' );
	if ( $post_type && 'post' !== $post_type ) {
		return;
	}

	$user = wp_get_current_user();
	if ( ! $user instanceof WP_User || ! in_array( 'administrator', (array) $user->roles, true ) ) {
		return;
	}

	if ( ! current_user_can( 'edit_others_posts' ) ) {
		return;
	}

	$query->set( 'author', '' );
	if ( ! isset( $_GET['post_status'] ) ) { // phpcs:ignore WordPress.Security.NonceVerification.Recommended
		$query->set( 'post_status', array( 'publish', 'future', 'draft', 'pending', 'private' ) );
	}
}
add_action( 'pre_get_posts', 'explore_jawai_admin_posts_list_query', 999 );

/**
 * Explain when wp-admin only shows a subset of posts.
 */
function explore_jawai_admin_posts_list_notice() {
	if ( ! is_admin() ) {
		return;
	}

	$screen = function_exists( 'get_current_screen' ) ? get_current_screen() : null;
	if ( ! $screen || 'edit-post' !== $screen->id ) {
		return;
	}

	$user = wp_get_current_user();
	if ( $user instanceof WP_User && explore_jawai_is_trusted_publisher( $user ) ) {
		return;
	}

	if ( current_user_can( 'edit_posts' ) && ! current_user_can( 'edit_others_posts' ) ) {
		echo '<div class="notice notice-warning"><p>';
		echo esc_html__(
			'You only see posts you authored. Log in with the site owner username (admin) to view and edit every article.',
			'explore-jawai'
		);
		echo '</p></div>';
	} elseif ( ! current_user_can( 'edit_posts' ) ) {
		echo '<div class="notice notice-error"><p>';
		echo esc_html__(
			'Your account cannot manage posts. Use the administrator account created during setup (username: admin).',
			'explore-jawai'
		);
		echo '</p></div>';
	}
}
add_action( 'admin_notices', 'explore_jawai_admin_posts_list_notice' );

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