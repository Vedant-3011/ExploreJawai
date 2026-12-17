<?php
/**
 * Reliable outbound mail for wp_mail() (password reset, CF7, etc.).
 *
 * Configure on the server only (never commit secrets):
 * 1) File: public_html/wp-mail-secrets.php (rsync/deploy does not overwrite if absent on repo)
 *    <?php
 *    define( 'EXPLORE_JAWAI_SMTP_HOST', 'smtp.hostinger.com' );
 *    define( 'EXPLORE_JAWAI_SMTP_PORT', 465 );
 *    define( 'EXPLORE_JAWAI_SMTP_USER', 'admin@explorejawai.com' );
 *    define( 'EXPLORE_JAWAI_SMTP_PASS', '…' );
 *    define( 'EXPLORE_JAWAI_SMTP_SECURE', 'ssl' ); // ssl | tls | none
 * 2) Or set the same keys as environment variables for PHP-FPM.
 *
 * @package Explore_Jawai
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

$explore_jawai_mail_secrets = ABSPATH . 'wp-mail-secrets.php';
if ( is_readable( $explore_jawai_mail_secrets ) ) {
	require_once $explore_jawai_mail_secrets;
}

/**
 * @param string $key Constant / env name.
 * @return string
 */
function explore_jawai_mail_config( $key ) {
	if ( defined( $key ) ) {
		$value = constant( $key );
		return is_string( $value ) || is_numeric( $value ) ? (string) $value : '';
	}
	$env = getenv( $key );
	return is_string( $env ) ? $env : '';
}

/**
 * @return bool
 */
function explore_jawai_mail_smtp_enabled() {
	$host = explore_jawai_mail_config( 'EXPLORE_JAWAI_SMTP_HOST' );
	$user = explore_jawai_mail_config( 'EXPLORE_JAWAI_SMTP_USER' );
	$pass = explore_jawai_mail_config( 'EXPLORE_JAWAI_SMTP_PASS' );
	return '' !== $host && '' !== $user && '' !== $pass;
}

/**
 * @param PHPMailer\PHPMailer\PHPMailer $phpmailer Mailer.
 */
function explore_jawai_mail_phpmailer_init( $phpmailer ) {
	if ( ! explore_jawai_mail_smtp_enabled() ) {
		return;
	}

	$host   = explore_jawai_mail_config( 'EXPLORE_JAWAI_SMTP_HOST' );
	$port   = (int) explore_jawai_mail_config( 'EXPLORE_JAWAI_SMTP_PORT' );
	$secure = strtolower( explore_jawai_mail_config( 'EXPLORE_JAWAI_SMTP_SECURE' ) );

	if ( $port < 1 ) {
		$port = ( 'tls' === $secure ) ? 587 : 465;
	}
	if ( ! in_array( $secure, array( 'ssl', 'tls', 'none' ), true ) ) {
		$secure = ( 587 === $port ) ? 'tls' : 'ssl';
	}

	$from = explore_jawai_mail_config( 'EXPLORE_JAWAI_SMTP_FROM' );
	if ( '' === $from ) {
		$from = explore_jawai_mail_config( 'EXPLORE_JAWAI_SMTP_USER' );
	}

	$phpmailer->isSMTP();
	$phpmailer->Host       = $host;
	$phpmailer->Port       = $port;
	$phpmailer->SMTPAuth   = true;
	$phpmailer->Username   = explore_jawai_mail_config( 'EXPLORE_JAWAI_SMTP_USER' );
	$phpmailer->Password   = explore_jawai_mail_config( 'EXPLORE_JAWAI_SMTP_PASS' );
	$phpmailer->SMTPSecure = ( 'none' === $secure ) ? '' : $secure;

	if ( is_email( $from ) ) {
		$phpmailer->setFrom( $from, 'Explore Jawai', false );
	}
}
add_action( 'phpmailer_init', 'explore_jawai_mail_phpmailer_init', 5 );

/**
 * Log wp_mail failures (server error_log) when SMTP not configured.
 *
 * @param WP_Error $error Error.
 */
function explore_jawai_mail_failed( $error ) {
	if ( ! $error instanceof WP_Error ) {
		return;
	}
	$msg = $error->get_error_message();
	if ( is_string( $msg ) && '' !== $msg ) {
		error_log( '[explore-jawai-mail] ' . $msg ); // phpcs:ignore WordPress.PHP.DevelopmentFunctions.error_log_error_log
	}
}
add_action( 'wp_mail_failed', 'explore_jawai_mail_failed' );