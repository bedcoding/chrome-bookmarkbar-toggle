// 확장 아이콘을 누르면 컴퓨터에 설치된 도우미에게 북마크바 단축키를 눌러 달라고 요청한다.
// 단축키는 맥에서 Cmd+Shift+B, 윈도우에서 Ctrl+Shift+B다.
// Chrome 확장 API에는 북마크바 표시 여부를 바꾸는 기능이 없어서 도우미를 거친다.

// mac/install.sh와 windows/install.ps1이 Chrome에 등록하는 네이티브 호스트 이름과 같아야 한다.
const HOST_NAME = 'local.bookmarkbar_toggle';
const TITLE = '북마크바 숨기기/표시';

const HOST_ERRORS = {
  // 맥 도우미만 보낸다.
  accessibility:
    '손쉬운 사용 권한이 필요합니다. 시스템 설정 > 개인정보 보호 및 보안 > 손쉬운 사용에서 BookmarkBarToggle을 켠 뒤 다시 누르세요.\n\nTurn on BookmarkBarToggle in System Settings > Privacy & Security > Accessibility, then click again.',
  // 윈도우 도우미만 보낸다.
  not_chrome_foreground:
    '크롬 창이 맨 앞에 있지 않아서 키를 누르지 않았습니다. 이 확장은 구글 크롬에서만 동작합니다. 크롬이라면 창을 한 번 클릭한 뒤 다시 누르세요.',
  event_failed: '키 입력을 만들지 못했습니다. 다시 눌러 보세요.',
};

chrome.action.onClicked.addListener(async () => {
  try {
    const res = await chrome.runtime.sendNativeMessage(HOST_NAME, { cmd: 'toggle' });
    if (res?.ok) {
      await clearError();
    } else {
      await showError(HOST_ERRORS[res?.error] ?? `도우미가 알 수 없는 응답을 보냈습니다: ${JSON.stringify(res)}`);
    }
  } catch (err) {
    const msg = String(err?.message ?? err);
    await showError(describeLaunchError(msg));
    // 도우미가 없거나 이 확장을 모르는 예전 도우미면 아이콘을 눌러도 아무 일이 없다. 그때 설치 방법을 연다.
    if (/not found|forbidden/.test(msg)) await chrome.tabs.create({ url: chrome.runtime.getURL('setup.html') });
  }
});

// Chrome이 도우미를 실행하지 못했을 때의 오류 문구를 읽을 수 있는 안내로 바꾼다.
function describeLaunchError(msg) {
  if (msg.includes('not found')) {
    return '도우미가 설치되어 있지 않습니다. 새로 열린 안내대로 설치한 뒤 다시 누르세요.';
  }
  if (msg.includes('forbidden')) {
    return '설치된 도우미가 이 확장을 허용하지 않습니다. 새로 열린 안내대로 도우미를 새로 받아 다시 설치한 뒤 누르세요.';
  }
  if (msg.includes('administrator')) {
    return '관리자 정책이 도우미 연결을 막고 있습니다. chrome://policy에서 NativeMessagingBlocklist 정책을 확인하세요.';
  }
  return `도우미를 실행하지 못했습니다. 윈도우라면 스마트 앱 컨트롤이나 보안 프로그램이 막았을 수 있습니다. (${msg})\n\nThe helper could not start. On Windows, Smart App Control or security software may have blocked it.`;
}

// 실패하면 아이콘에 빨간 !를 붙이고, 마우스를 올렸을 때 원인이 보이게 한다.
async function showError(text) {
  await chrome.action.setBadgeBackgroundColor({ color: '#d93025' });
  await chrome.action.setBadgeText({ text: '!' });
  await chrome.action.setTitle({ title: `${TITLE}\n\n${text}` });
}

async function clearError() {
  await chrome.action.setBadgeText({ text: '' });
  await chrome.action.setTitle({ title: TITLE });
}
