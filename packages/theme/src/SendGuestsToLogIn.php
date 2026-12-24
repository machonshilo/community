<?php

namespace MachonShilo\Theme;

use Flarum\Http\RequestUtil;
use Flarum\Http\UrlGenerator;
use Laminas\Diactoros\Response\RedirectResponse;
use Psr\Http\Message\ResponseInterface;
use Psr\Http\Message\ServerRequestInterface;
use Psr\Http\Server\MiddlewareInterface;
use Psr\Http\Server\RequestHandlerInterface;

/**
 * Admin pages are useless to guests: send them to the forum with ?login=admin, where js/forum.js opens the
 * log-in form and, once they are logged in, brings them back to /admin.
 */
class SendGuestsToLogIn implements MiddlewareInterface
{
    public function __construct(protected UrlGenerator $url)
    {
    }

    public function process(ServerRequestInterface $request, RequestHandlerInterface $handler): ResponseInterface
    {
        if ($request->getMethod() === 'GET' && RequestUtil::getActor($request)->isGuest()) {
            return new RedirectResponse($this->url->to('forum')->base().'/?login=admin');
        }

        return $handler->handle($request);
    }
}
